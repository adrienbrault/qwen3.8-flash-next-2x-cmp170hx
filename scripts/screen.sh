#!/usr/bin/env bash
# A/B screen; run as a Docker-enabled user with systemctl permission when SERVICE is active.
# Usage: screen.sh "pp2-s32-kv20-pc4-cand pp2-s32-kv20-pc4-pleearly-fuse-plefast-ppbal-cand"
# Repeat the arm list for interleaved x2. SHAPES and PREFILL_REPS pass through to bench.sh.
# Suffixes: -nomtp, -s8/-s16/-s24/-s32, -kvN, -mtpN, -mbtN, -pcN, -pletN,
# -splitN, -lpA_B, -int8, -fp8, -schedN, -cand, -pleearly, -fuse, -plefast, -ppbal, -dmtp,
# -marlin, -w8, -w8g128, -w8h (target head), -w8hd (target + draft head), -ssmbf16. QUALITY=1 runs quality probes instead of throughput.
set -euo pipefail
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd -- "$SCRIPT_DIR/.." && pwd)
HOST_ENV=${HOST_ENV:-$SCRIPT_DIR/host.env}
[[ -f $HOST_ENV ]] || { echo "Create scripts/host.env first" >&2; exit 1; }
# Match serve.sh's host settings, including endpoint, checkpoint and image.
set -a
source "$HOST_ENV"
set +a
ARMS=${1:-"tp2 pp2"}
R=${R:-$REPO_ROOT/.runtime/results/$(date -u +%Y-%m-%dT%H%M%SZ)-flashnext-vllm-screen}
mkdir -p -- "$R"
R=$(cd -- "$R" && pwd)
PORT=${PORT:-8022}
SERVED=${SERVED_MODEL_NAME:-flashnext}
export SERVED VLLM_API_KEY=${VLLM_API_KEY:-}
export TOK=${TOK:-${MODEL_DIR:?Set MODEL_DIR in host.env}}
CANDIDATE_IMAGE=${CANDIDATE_IMAGE:-qwen38-flash-next-170hx:cand}
SERVICE=${SERVICE-flashnext}
CONTAINER_NAME=qwen38-flash-next
BOOT_TIMEOUT=${BOOT_TIMEOUT:-2400}
# Prevent overlapping screens on this host.
exec 9>"$REPO_ROOT/.runtime-screen.lock"
flock -n 9 || { echo "Another screen holds this checkout" >&2; exit 1; }
log() { echo "[$(date -u +%FT%TZ)] $*" | tee -a "$R/run.log"; }
service_cmd() {
  if (( EUID == 0 )); then systemctl "$@"; else sudo systemctl "$@"; fi
}
restore=0
MON=
ARM_PID=
stop_arm() {
  docker stop -t 30 "$CONTAINER_NAME" >/dev/null 2>&1 || true
  if [[ -n $ARM_PID ]]; then
    kill "$ARM_PID" 2>/dev/null || true
    wait "$ARM_PID" 2>/dev/null || true
    ARM_PID=
  fi
}
cleanup() {
  rc=$?
  trap - EXIT
  [[ -z $MON ]] || kill "$MON" 2>/dev/null || true
  stop_arm
  if (( restore )); then
    service_cmd start "$SERVICE" || { echo "Failed to restore $SERVICE" >&2; rc=1; }
  fi
  exit "$rc"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
if [[ -n $SERVICE ]] && systemctl is-active -q "$SERVICE"; then
  restore=1
  service_cmd stop "$SERVICE"
fi
if docker ps -q -f "name=^/${CONTAINER_NAME}$" | grep -q .; then
  log "Container already running outside the managed service; stop it before the screen"
  # Do not stop a container we did not start.
  trap - EXIT
  if (( restore )); then service_cmd start "$SERVICE"; fi
  exit 1
fi
nvidia-smi --query-gpu=timestamp,index,temperature.gpu,temperature.memory,power.draw,power.limit,clocks.sm,utilization.gpu,memory.used,ecc.errors.corrected.volatile.total \
  --format=csv -l 2 > "$R/monitor.csv" 2>&1 &
MON=$!
first=
index=0
failed=0
for a in $ARMS; do
  [[ $a =~ ^(tp2|pp2)($|-) && $a =~ ^[a-zA-Z0-9_-]+$ ]] || { log "Invalid arm: $a"; exit 2; }
  index=$((index + 1))
  label=$(printf '%02d-%s' "$index" "$a")
  x=$R/arm-$label.env
  # Reset every served optimization so an unqualified arm is a control.
  cat > "$x" <<'ENV'
QWEN38_PP=1
QWEN38_HOT_ONLY=512
CPU_OFFLOAD_GB=0
MAX_NUM_SEQS=1
KV_CACHE_MEMORY_BYTES=4429185024
MAX_NUM_BATCHED_TOKENS=8192
MTP_DEPTH=3
EXTRA_VLLM_ARGS=
QWEN38_PREFILL_CHUNKS=0
QWEN38_PLE_EARLY=0
QWEN38_FUSE_SIGMOID_MUL=0
QWEN38_DEFER_SHARED_ADD=0
QWEN38_FUSE_QSA_ZEROFILL=0
QWEN38_PLE_FAST=0
QWEN38_PP_BALANCE=0
QWEN38_DYNAMIC_MTP_GRAPHS=0
unset QWEN38_W8_DENSE QWEN38_W8_SCOPE QWEN38_W8_GROUP_SIZE
unset QWEN38_PLE_THREADS VLLM_PP_LAYER_PARTITION
VLLM_PREFIX_CACHE_RETENTION_INTERVAL=1600
KV_CACHE_DTYPE=auto
ENV
  case ${a%%-*} in
    tp2) echo 'QWEN38_HOT_ONLY=254' >> "$x" ;;
    pp2) printf '%s\n' 'QWEN38_HOT_ONLY=510' 'QWEN38_PP=2' 'EXTRA_VLLM_ARGS="--mamba-ssm-cache-dtype float32"' >> "$x" ;;
  esac
  [[ $a == *-nomtp ]] && printf '%s\n' 'MTP_DEPTH=0' 'VLLM_PREFIX_CACHE_RETENTION_INTERVAL=1568' >> "$x"
  [[ $a == tp2-nomtp ]] && echo 'EXTRA_VLLM_ARGS="--mamba-ssm-cache-dtype float32"' >> "$x"
  shapes="c1 prefill"
  if [[ $a =~ -s(8|16|24|32)($|-) ]]; then
    printf '%s\n' 'QWEN38_HOT_ONLY=0' 'CPU_OFFLOAD_GB=0' "MAX_NUM_SEQS=${BASH_REMATCH[1]}" 'QWEN38_PLE_MMAP=1' 'QWEN38_PLE_MMAP_DIR=/model' 'QWEN38_PLE_PREFAULT=0' >> "$x"
    shapes="c1 c4 c8 prefill"
    [[ ${BASH_REMATCH[1]} == 16 ]] && { echo 'KV_CACHE_MEMORY_BYTES=8858370048' >> "$x"; shapes="c1 c4 c8 c16 prefill"; }
    [[ ${BASH_REMATCH[1]} == 24 ]] && shapes="c1 c8 c16 c24 prefill"
    [[ ${BASH_REMATCH[1]} == 32 ]] && shapes="c1 c8 c16 c24 c32 prefill"
  fi
  [[ $a == *-int8* ]] && echo 'KV_CACHE_DTYPE=int8_per_token_head' >> "$x"
  [[ $a == *-fp8* ]] && echo 'KV_CACHE_DTYPE=fp8_per_token_head' >> "$x"
  [[ $a =~ -split([0-9]+)($|-) ]] && echo "VLLM_PP_LAYER_PARTITION=${BASH_REMATCH[1]},$(( 48 - BASH_REMATCH[1] ))" >> "$x"
  if [[ $a =~ -sched([0-9]+)($|-) ]]; then
    m=${BASH_REMATCH[1]}
    echo "EXTRA_VLLM_ARGS=\"--mamba-ssm-cache-dtype float32 --speculative-config {\\\"method\\\":\\\"mtp\\\",\\\"num_speculative_tokens\\\":3,\\\"use_local_argmax_reduction\\\":true,\\\"model\\\":\\\"/model/runtime/mtp-int4-g32\\\",\\\"num_speculative_tokens_per_batch_size\\\":[[1,$m,3],[$((m + 1)),32,2]]}\"" >> "$x"
  fi
  [[ $a =~ -plet([0-9]+)($|-) ]] && echo "QWEN38_PLE_THREADS=${BASH_REMATCH[1]}" >> "$x"
  if [[ $a =~ -kv([0-9]+)($|-) ]]; then
    echo "KV_CACHE_MEMORY_BYTES=$(( BASH_REMATCH[1] * 1024 * 1024 * 1024 ))" >> "$x"; shapes="$shapes prefill128k"
  fi
  if [[ $a =~ -mtp([1-7]) ]]; then
    echo "MTP_DEPTH=${BASH_REMATCH[1]}" >> "$x"; shapes=${shapes/ prefill/}
    [[ ${BASH_REMATCH[1]} == 4 ]] && echo 'VLLM_PREFIX_CACHE_RETENTION_INTERVAL=1616' >> "$x"
  fi
  [[ $a =~ -mbt([0-9]+)($|-) ]] && echo "MAX_NUM_BATCHED_TOKENS=${BASH_REMATCH[1]}" >> "$x"
  [[ $a == *-cand* ]] && printf 'IMAGE=%q\n' "$CANDIDATE_IMAGE" >> "$x"
  [[ $a == *-pleearly* ]] && echo 'QWEN38_PLE_EARLY=1' >> "$x"
  [[ $a == *-plefast* ]] && echo 'QWEN38_PLE_FAST=1' >> "$x"
  [[ $a =~ -lp([0-9]+)_([0-9]+)($|-) ]] && echo "VLLM_PP_LAYER_PARTITION=${BASH_REMATCH[1]},${BASH_REMATCH[2]}" >> "$x"
  [[ $a == *-ppbal* ]] && echo 'QWEN38_PP_BALANCE=1' >> "$x"
  [[ $a == *-dmtp* ]] && echo 'QWEN38_DYNAMIC_MTP_GRAPHS=1' >> "$x"
  [[ $a == *-fuse* ]] && printf '%s\n' 'QWEN38_FUSE_SIGMOID_MUL=1' 'QWEN38_DEFER_SHARED_ADD=1' 'QWEN38_FUSE_QSA_ZEROFILL=1' >> "$x"
  [[ $a =~ -pc([0-9]+)($|-) ]] && echo "QWEN38_PREFILL_CHUNKS=${BASH_REMATCH[1]}" >> "$x"
  [[ $a == *-marlin* ]] && echo 'EXTRA_VLLM_ARGS="--mamba-ssm-cache-dtype float32 --moe-backend marlin"' >> "$x"
  if [[ $a =~ -w8(g128|hd|h)?($|-) ]]; then
    printf '%s\n' 'QWEN38_W8_DENSE=int8' 'QWEN38_W8_SCOPE=gdn,qsa,out' 'QWEN38_W8_GROUP_SIZE=-1' >> "$x"
    [[ $a == *-w8g128* ]] && echo 'QWEN38_W8_GROUP_SIZE=128' >> "$x"
    if [[ $a =~ -w8hd($|-) ]]; then
      echo 'QWEN38_W8_SCOPE=gdn,qsa,out,head,draft_head' >> "$x"
    elif [[ $a =~ -w8h($|-) ]]; then
      echo 'QWEN38_W8_SCOPE=gdn,qsa,out,head' >> "$x"
    fi
  fi
  [[ $a == *-ssmbf16* ]] && echo 'EXTRA_VLLM_ARGS="--mamba-ssm-cache-dtype bfloat16 --moe-backend marlin"' >> "$x"
  shapes=${SHAPES:-$shapes}
  for attempt in 1 2; do
    "$SCRIPT_DIR/serve.sh" "$x" > "$R/serve-$label.log" 2>&1 &
    ARM_PID=$!
    t0=$(date +%s)
    until curl -sf -m 3 "http://127.0.0.1:$PORT/health" >/dev/null; do
      kill -0 "$ARM_PID" 2>/dev/null || break
      (( $(date +%s) - t0 <= BOOT_TIMEOUT )) || break
      if grep -qE 'Engine core initialization failed|EngineCore failed to start' "$R/serve-$label.log"; then break; fi
      sleep 5
    done
    if curl -sf -m 3 "http://127.0.0.1:$PORT/health" >/dev/null; then break; fi
    blk=$(grep -oE 'multiple of scheduler_block_size \(([0-9]+)\)' "$R/serve-$label.log" | head -1 | grep -oE '[0-9]+' || true)
    stop_arm
    if [[ $attempt == 1 && -n $blk ]]; then
      printf 'VLLM_PREFIX_CACHE_RETENTION_INTERVAL=%s\n' "$blk" >> "$x"
      log "$label: retry with retention interval $blk"
      mv "$R/serve-$label.log" "$R/serve-$label.try1.log"
    else
      break
    fi
  done
  if ! curl -sf -m 3 "http://127.0.0.1:$PORT/health" >/dev/null; then
    log "$label: BOOT FAILED; see local serve log"
    failed=1
  else
    log "$label: up in $(( $(date +%s) - t0 )) seconds"
    if ! python3 "$SCRIPT_DIR/known_answers.py" "$PORT" 2 > "$R/known-$label.txt" 2>&1; then
      log "$label: known-answer check failed; skipping throughput"
      failed=1
    else
      log "$label: $(tail -1 "$R/known-$label.txt")"
      python3 "$SCRIPT_DIR/greedy_ident.py" "$PORT" "$R/ident-$label.json"
      if [[ -n $first ]]; then
        # Diagnostic only: identical configurations also differ between boots.
        python3 "$SCRIPT_DIR/greedy_ident.py" --compare "$R/ident-$first.json" "$R/ident-$label.json" >> "$R/run.log" || true
      else
        first=$label
      fi
      if [[ ${QUALITY:-0} == 1 ]]; then
        if ! bash "$SCRIPT_DIR/quality/quality.sh" "$PORT" "$R" "$label" 2>&1 | tee -a "$R/run.log"; then
          failed=1
        fi
      else
        if ! SHAPES="$shapes" PREFILL_REPS="${PREFILL_REPS:-1}" "$SCRIPT_DIR/bench.sh" "$PORT" "$R" "$label" 2>&1 | tee -a "$R/run.log"; then
          failed=1
        fi
        if ! python3 "$SCRIPT_DIR/decode_probe.py" "$PORT" 2 2>&1 | sed "s/^/$label probe /" | tee -a "$R/run.log"; then
          failed=1
        fi
      fi
    fi
  fi
  stop_arm
  sleep 3
done
log done
exit "$failed"
