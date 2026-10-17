#!/usr/bin/env bash
# Quality probes for one booted arm; see README.md. Usage: quality.sh PORT OUTDIR ARM
set -euo pipefail
[[ $# == 3 ]] || { echo "Usage: quality.sh PORT OUTDIR ARM" >&2; exit 2; }
P=$1 R=$2 A=$3
[[ $A =~ ^[a-zA-Z0-9_-]+$ ]] || { echo "Invalid arm label" >&2; exit 2; }
D=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
C=${CORPUS:?Set CORPUS to a reviewed JSONL corpus; see scripts/quality/README.md}
[[ -s $C ]] || { echo "CORPUS must be a nonempty file" >&2; exit 2; }
mkdir -p -- "$R"
U="http://127.0.0.1:$P"
# Read authentication from the environment without putting the key in command arguments.
M=$(python3 - "$U" <<'PY'
import json, os, sys, urllib.request
headers = {}
if os.environ.get("VLLM_API_KEY"):
    headers["Authorization"] = "Bearer " + os.environ["VLLM_API_KEY"]
request = urllib.request.Request(sys.argv[1] + "/v1/models", headers=headers)
with urllib.request.urlopen(request, timeout=30) as response:
    print(json.load(response)["data"][0]["id"])
PY
)
t=$(date +%s)
python3 "$D/fidelity_ladder.py" --url "$U" --model "$M" --corpus "$C" --out "$R/dense-$A.jsonl" --logprobs 20 > "$R/dense-$A.log" 2>&1
echo "$A quality: dense $(wc -l < "$R/dense-$A.jsonl") positions in $(( $(date +%s) - t )) s"; t=$(date +%s)
python3 "$D/fidelity_ladder.py" --url "$U" --model "$M" --corpus "$C" --out "$R/depth-$A.jsonl" --logprobs 20 --mode depth2 \
  --depths 16000,64000,120000 --depth-bases "${DEPTH_BASES:-4}" --depth-conts "${DEPTH_CONTS:-25}" > "$R/depth-$A.log" 2>&1
echo "$A quality: depth $(wc -l < "$R/depth-$A.jsonl") records in $(( $(date +%s) - t )) s"; t=$(date +%s)
python3 "$D/decode_fidelity.py" run --url "$U" --model "$M" --corpus "$C" --out "$R/dec0-$A.jsonl" --chunks "${DEC0_CHUNKS:-60}" --ctx 0 --tokens 128 > "$R/dec0-$A.log" 2>&1
python3 "$D/decode_fidelity.py" run --url "$U" --model "$M" --corpus "$C" --out "$R/dec30k-$A.jsonl" --chunks "${DEC30_CHUNKS:-30}" --ctx 30000 --tokens 128 > "$R/dec30k-$A.log" 2>&1
echo "$A quality: decode $(cat "$R/dec0-$A.jsonl" "$R/dec30k-$A.jsonl" | wc -l) chunks in $(( $(date +%s) - t )) s"
