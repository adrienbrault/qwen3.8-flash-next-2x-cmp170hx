#!/usr/bin/env bash
# Chat throughput and random-token prefill against a local vLLM endpoint.
# Usage: bench.sh <port> <result-dir> <label>
# TOK or MODEL_DIR: tokenizer; VLLM_BIN: CLI executable; SERVED: API model name.
# OUT=512; SHAPES="c1 c4 c8 prefill"; PREFILL_REPS=1; VLLM_API_KEY: optional auth.
# Each invocation gets a fresh seed, and prefill shapes use separate seed offsets.
set -euo pipefail
PORT=${1:?port} R=${2:?result dir} L=${3:?label}
VLLM_BIN=${VLLM_BIN:-vllm}
M=${TOK:-${MODEL_DIR:?Set TOK or MODEL_DIR to the tokenizer directory}}
export OPENAI_API_KEY=${VLLM_API_KEY:-${OPENAI_API_KEY:-}}
OUT=${OUT:-512}
SHAPES=${SHAPES:-"c1 c4 c8 prefill"}
PR=${PREFILL_REPS:-1}
[[ $OUT =~ ^[1-9][0-9]*$ && $PR =~ ^[1-9][0-9]*$ ]] || { echo "OUT and PREFILL_REPS must be positive integers" >&2; exit 2; }
for shape in $SHAPES; do
  case $shape in
    c1|c4|c8|c16|c24|c32|prefill|prefill16k|prefill32k|prefill128k) ;;
    *) echo "Unknown shape: $shape" >&2; exit 2 ;;
  esac
done
mkdir -p "$R"
SEED=${BENCH_SEED:-$(python3 -c 'import secrets; print(secrets.randbelow(2147483640))')}
[[ $SEED =~ ^[0-9]+$ ]] || { echo "BENCH_SEED must be a nonnegative integer" >&2; exit 2; }

P=$R/prompts.jsonl
[[ -s $P ]] || python3 - "$P" <<'EOF'
import json, sys
topics = ["how a B-tree keeps itself balanced", "TCP congestion control", "how a CPU branch predictor works",
          "garbage collection in the JVM", "how DNS resolution works end to end", "the Raft consensus algorithm",
          "how a transformer language model generates text", "copy-on-write filesystems like ZFS",
          "how HTTPS certificates are validated", "database write-ahead logging", "how Git stores history",
          "virtual memory and page tables", "how a hash map handles collisions", "Kubernetes pod scheduling",
          "how JPEG compression works", "the CAP theorem with examples"]
tasks = ["Explain {t} to an experienced engineer. Be thorough, use concrete examples, and cover edge cases.",
         "Write a detailed tutorial on {t}, with sections, a worked example, and common mistakes."]
code = ["Write a Python implementation of an LRU cache with O(1) operations, with docstrings and unit tests.",
        "Write a Rust function that parses an INI file into a nested HashMap, with error handling and tests.",
        "Write a TypeScript module implementing a debounced, cancellable fetch wrapper, with usage examples.",
        "Write a Go HTTP server with graceful shutdown, structured logging and a health endpoint.",
        "Write a SQL schema for a library system (books, members, loans) with indexes and example queries.",
        "Write a bash script that rotates log files by size, keeps N copies and compresses old ones.",
        "Write a C function that reverses a singly linked list in place, plus a test harness.",
        "Write a Python asyncio crawler with a concurrency limit, retries and a politeness delay."]
ps = [t.format(t=x) for x in topics for t in tasks] + code
ps += [p + " Start with a three-line summary." for p in ps[:40]] + [p + " End with a short FAQ." for p in ps[:40]]
with open(sys.argv[1], "w") as f:
    for p in ps: f.write(json.dumps({"prompt": p}) + "\n")
print(len(ps), "prompts")
EOF

run() {   # shape, extra args
  local s=$1; shift
  "$VLLM_BIN" bench serve --backend openai-chat --endpoint /v1/chat/completions --base-url "http://127.0.0.1:$PORT" \
    --model "${SERVED:-flashnext}" --tokenizer "$M" --seed "$SEED" --temperature 0 --ignore-eos \
    --save-result --result-dir "$R" --result-filename "$L-$s.json" "$@" > "$R/$L-$s.log" 2>&1 \
    || { echo "$L $s FAILED (see $R/$L-$s.log)"; return 1; }
  python3 - "$R/$L-$s.json" "$L" "$s" "$@" <<'EOF'
import json, sys
d = json.load(open(sys.argv[1]))
args = sys.argv[4:]
expected = int(args[args.index("--num-prompts") + 1])
if d.get("failed", 0) or d["completed"] != expected:
    raise SystemExit(f"Incomplete benchmark: completed {d['completed']}/{expected}, failed {d.get('failed', 0)}")
if not sys.argv[3].startswith("prefill"):
    length = int(args[args.index("--custom-output-len") + 1])
    if d.get("total_output_tokens", d.get("total_output")) != expected * length:
        raise SystemExit("Output token count did not reach the requested length")
tpot = d.get("mean_tpot_ms") or 0
if sys.argv[3].startswith("prefill"):   # one request at a time: prompt tokens / time to first token
    print(f"{sys.argv[2]:>14} {sys.argv[3]:>8}: ok {d['completed']}  prompt processing "
          f"{d['total_input_tokens'] / d['completed'] / (d['mean_ttft_ms'] / 1000):7.0f} tok/s"
          f"  ({d['total_input_tokens'] // d['completed']} tokens per prompt)"); sys.exit()
print(f"{sys.argv[2]:>14} {sys.argv[3]:>8}: ok {d['completed']}/{d.get('num_prompts', d['completed'])}"
      f"  wall-out {d['output_throughput']:7.1f} tok/s  per-stream {1000 / tpot if tpot else 0:6.1f} tok/s"
      f"  TTFT {d['mean_ttft_ms']:7.0f} ms  in {d['total_input_tokens']} out {d.get('total_output_tokens', d.get('total_output'))} tok")
EOF
}
dec() { run "c$1" --dataset-name custom --dataset-path "$P" --custom-output-len "$OUT" --num-prompts "$2" --max-concurrency "$1" --disable-shuffle; }
[[ " $SHAPES " == *" c1 "* ]] && dec 1 6
[[ " $SHAPES " == *" c4 "* ]] && dec 4 16
[[ " $SHAPES " == *" c8 "* ]] && dec 8 40
[[ " $SHAPES " == *" c16 "* ]] && dec 16 40   # the 40 prompts once; 16 in flight until the last 8 drain
[[ " $SHAPES " == *" c24 "* ]] && dec 24 72   # each prompt up to twice: 24 in flight for 2/3 of the run
[[ " $SHAPES " == *" c32 "* ]] && dec 32 96
[[ " $SHAPES " == *" prefill128k "* ]] && run prefill128k --dataset-name random --random-input-len 126976 --random-output-len 1 --num-prompts $((1 * PR)) --max-concurrency 1 --seed $((SEED + 1))
[[ " $SHAPES " == *" prefill16k "* ]] && run prefill16k --dataset-name random --random-input-len 16384 --random-output-len 1 --num-prompts $((2 * PR)) --max-concurrency 1 --seed $((SEED + 2))
[[ " $SHAPES " == *" prefill32k "* ]] && run prefill32k --dataset-name random --random-input-len 32768 --random-output-len 1 --num-prompts $((2 * PR)) --max-concurrency 1 --seed $((SEED + 3))
[[ " $SHAPES " == *" prefill "* ]] && run prefill8k --dataset-name random --random-input-len 8192 --random-output-len 1 --num-prompts $((4 * PR)) --max-concurrency 1 --seed $((SEED + 4))

exit 0
