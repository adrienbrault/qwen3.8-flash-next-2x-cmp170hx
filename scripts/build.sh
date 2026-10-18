#!/usr/bin/env bash
# Fetch the served runtime and build its image recipe. Run on a Linux Docker host.
set -euo pipefail
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd -- "$SCRIPT_DIR/.." && pwd)
SOURCE_DIR=${SOURCE_DIR:-$REPO_ROOT/.runtime/vllm}
IMAGE=${IMAGE:-qwen38-flash-next-170hx:067236d}
REV=067236d1958a27018eb9d35651cc1e8a822a2274
REMOTE=https://github.com/adrienbrault/vllm.git
BRANCH=adrien/dominik-4dca58f/170hx

if [[ ! -d $SOURCE_DIR/.git ]]; then
  [[ ! -e $SOURCE_DIR ]] || { echo "SOURCE_DIR already exists without a Git checkout" >&2; exit 1; }
  mkdir -p -- "$(dirname -- "$SOURCE_DIR")"
  git clone --single-branch --branch "$BRANCH" "$REMOTE" "$SOURCE_DIR"
else
  [[ $(git -C "$SOURCE_DIR" remote get-url origin) == "$REMOTE" ]] || {
    echo "SOURCE_DIR origin does not match $REMOTE" >&2; exit 1;
  }
  [[ -z $(git -C "$SOURCE_DIR" status --porcelain --untracked-files=all) ]] || {
    echo "SOURCE_DIR has changes; use a clean dedicated checkout" >&2; exit 1;
  }
  git -C "$SOURCE_DIR" fetch origin "$BRANCH"
fi
git -C "$SOURCE_DIR" checkout --detach "$REV"
RESOLVED_REV=$(git -C "$SOURCE_DIR" rev-parse HEAD)
[[ $RESOLVED_REV == "$REV"* ]] || { echo "Runtime revision mismatch" >&2; exit 1; }
# Ignored bytecode inside an overlay also fails its image manifest check.
[[ -z $(git -C "$SOURCE_DIR" ls-files --others --ignored --exclude-standard runtime/vllm-overlay) ]] || {
  echo "Ignored files in runtime/vllm-overlay; use a fresh SOURCE_DIR" >&2; exit 1;
}
docker build --pull -f "$SOURCE_DIR/docker/Dockerfile" \
  --label "org.opencontainers.image.revision=$RESOLVED_REV" \
  --label "org.opencontainers.image.source=$REMOTE" \
  -t "$IMAGE" "$SOURCE_DIR"
docker image inspect --format '{{.Id}}' "$IMAGE"
