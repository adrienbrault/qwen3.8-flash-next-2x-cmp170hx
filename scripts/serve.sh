#!/usr/bin/env bash
# Start the pinned runtime with host settings, served policy, then an optional arm.
set -euo pipefail
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd -- "$SCRIPT_DIR/.." && pwd)
HOST_ENV=${HOST_ENV:-$SCRIPT_DIR/host.env}
SERVING_ENV=${SERVING_ENV:-$SCRIPT_DIR/serving.env}
[[ $# -le 1 ]] || { echo "Usage: serve.sh [override.env]" >&2; exit 2; }
OVERRIDE=${1:-}
if [[ -n $OVERRIDE ]]; then
  OVERRIDE=$(cd -- "$(dirname -- "$OVERRIDE")" && pwd)/$(basename -- "$OVERRIDE")
fi
[[ -f $HOST_ENV ]] || { echo "Copy scripts/host.env.example to scripts/host.env and edit MODEL_DIR" >&2; exit 1; }
set -a
source "$HOST_ENV"
source "$SERVING_ENV"
[[ -z $OVERRIDE ]] || source "$OVERRIDE"
set +a
: "${MODEL_DIR:?Set MODEL_DIR in host.env}"
: "${SOURCE_DIR:?Set SOURCE_DIR in host.env}"
: "${JIT_CACHE_DIR:?Set JIT_CACHE_DIR in host.env}"
[[ $MODEL_DIR == /* && -d $MODEL_DIR ]] || { echo "MODEL_DIR must be an existing absolute directory" >&2; exit 1; }
[[ $SOURCE_DIR == /* && -x $SOURCE_DIR/scripts/docker_serve.sh ]] || { echo "Build the runtime first with scripts/build.sh" >&2; exit 1; }
[[ $JIT_CACHE_DIR == /* ]] || { echo "JIT_CACHE_DIR must be absolute" >&2; exit 1; }
mkdir -p -- "$JIT_CACHE_DIR"
cd -- "$SOURCE_DIR"
exec ./scripts/docker_serve.sh
