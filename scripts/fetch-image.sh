#!/bin/bash
# Note: This code is purely AI-generated.
# Fetch, verify, and reassemble a direct or chunked release artifact without mounting drives.

set -euo pipefail
# shellcheck source=build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/build/common.sh"

DEST_DIR=""
WORK_DIR=""
PUBKEY="$ROOT/config/signing/release-signing.pub"
LOCAL_DIR=""
RCLONE_PATH=""
STREAM_RCLONE=""
REPO=""
TAG=""
STREAM_GITHUB=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dest-dir) DEST_DIR="${2:?}"; shift 2 ;;
    --work-dir) WORK_DIR="${2:?}"; shift 2 ;;
    --pubkey) PUBKEY="${2:?}"; shift 2 ;;
    --local-dir) LOCAL_DIR="${2:?}"; shift 2 ;;
    --rclone) RCLONE_PATH="${2:?}"; shift 2 ;;
    --stream-rclone) STREAM_RCLONE="${2:?}"; shift 2 ;;
    --repo) REPO="${2:?}"; shift 2 ;;
    --tag) TAG="${2:?}"; shift 2 ;;
    --stream) STREAM_GITHUB=1; shift ;;
    *) die "unknown argument: $1" ;;
  esac
done
[[ -n "$DEST_DIR" ]] || die "usage: fetch-image.sh --dest-dir DIR (--local-dir DIR | --rclone REMOTE | --stream-rclone REMOTE | --repo OWNER/REPO --tag TAG [--stream])"
require_cmd sha256sum python3
mkdir -p "$DEST_DIR"
DEST_DIR="$(cd "$DEST_DIR" && pwd)"

artifact_name_from_manifest() {
  python3 - "$1" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as fh:
    print(json.load(fh)["artifact_name"])
PY
}

if [[ "$STREAM_GITHUB" -eq 1 ]]; then
  [[ -n "$REPO" && -n "$TAG" ]] || die "--stream requires --repo OWNER/REPO --tag TAG"
  ARGS=(--repo "$REPO" --tag "$TAG" --dest-dir "$DEST_DIR" --pubkey "$PUBKEY")
  [[ -z "$WORK_DIR" ]] || ARGS+=(--work-dir "$WORK_DIR")
  exec bash "$ROOT/scripts/fetch-stream-repo.sh" "${ARGS[@]}"
fi

if [[ -n "$STREAM_RCLONE" ]]; then
  require_cmd rclone
  OWN_RCLONE_WORK=0
  if [[ -z "$WORK_DIR" ]]; then
    WORK_DIR="$(mktemp -d)"
    OWN_RCLONE_WORK=1
    trap '[[ "$OWN_RCLONE_WORK" -eq 0 ]] || rm -rf -- "$WORK_DIR"' EXIT
  fi
  mkdir -p "$WORK_DIR"
  WORK_DIR="$(cd "$WORK_DIR" && pwd)"
  for name in manifest.json SHA256SUMS SHA256SUMS.sig; do
    rclone copyto "$STREAM_RCLONE/$name" "$WORK_DIR/$name"
  done
  bash "$ROOT/scripts/verify-release.sh" --dir "$WORK_DIR" --pubkey "$PUBKEY" --meta-only
  ISO_NAME="$(artifact_name_from_manifest "$WORK_DIR/manifest.json")"
  ISO_PATH="$DEST_DIR/$ISO_NAME"
  [[ ! -e "$ISO_PATH" ]] || die "refusing to overwrite existing image: $ISO_PATH"
  python3 - "$WORK_DIR/manifest.json" "$STREAM_RCLONE" "$ISO_PATH" <<'PY'
import hashlib, json, os, subprocess, sys
manifest_path, remote, out_path = sys.argv[1:]
with open(manifest_path, encoding="utf-8") as fh:
    m = json.load(fh)
h = hashlib.sha256()
total = 0
try:
    with open(out_path, "wb") as out:
        for chunk in m["chunks"]:
            proc = subprocess.Popen(["rclone", "cat", f"{remote}/{chunk['name']}"],
                                    stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            ch = hashlib.sha256()
            size = 0
            assert proc.stdout is not None
            for block in iter(lambda: proc.stdout.read(4 * 1024 * 1024), b""):
                ch.update(block)
                h.update(block)
                out.write(block)
                size += len(block)
            err = proc.stderr.read().decode(errors="replace") if proc.stderr else ""
            if proc.wait() != 0:
                raise SystemExit(f"rclone cat failed for {chunk['name']}: {err}")
            if size != chunk["size"] or ch.hexdigest() != chunk["sha256"]:
                raise SystemExit(f"chunk verification failed: {chunk['name']}")
            total += size
except BaseException:
    if os.path.exists(out_path):
        os.remove(out_path)
    raise
if total != m["artifact_size"] or h.hexdigest() != m["artifact_sha256"]:
    os.remove(out_path)
    raise SystemExit("final artifact hash/size mismatch")
PY
  bash "$ROOT/scripts/verify-release.sh" --dir "$WORK_DIR" --pubkey "$PUBKEY" --meta-only --iso "$ISO_PATH"
  log "streamed and verified image ready: $ISO_PATH"
  exit 0
fi

[[ -n "$WORK_DIR" ]] || WORK_DIR="$DEST_DIR/.fetch-staging"
mkdir -p "$WORK_DIR"
WORK_DIR="$(cd "$WORK_DIR" && pwd)"
if [[ -n "$LOCAL_DIR" ]]; then
  require_dir "$LOCAL_DIR"
  cp -a -- "$LOCAL_DIR"/. "$WORK_DIR"/
elif [[ -n "$RCLONE_PATH" ]]; then
  require_cmd rclone
  rclone copy "$RCLONE_PATH" "$WORK_DIR"
elif [[ -n "$REPO" && -n "$TAG" ]]; then
  require_cmd gh
  gh release download "$TAG" --repo "$REPO" --dir "$WORK_DIR"
else
  die "one of --local-dir, --rclone, --stream-rclone, or --repo+--tag is required"
fi

bash "$ROOT/scripts/verify-release.sh" --dir "$WORK_DIR" --pubkey "$PUBKEY"
ISO_NAME="$(artifact_name_from_manifest "$WORK_DIR/manifest.json")"
ISO_PATH="$DEST_DIR/$ISO_NAME"
[[ ! -e "$ISO_PATH" ]] || die "refusing to overwrite existing image: $ISO_PATH"
(
  cd "$WORK_DIR"
  python3 - manifest.json <<'PY' | xargs -r cat -- > "$ISO_PATH"
import json, shlex, sys
with open(sys.argv[1], encoding="utf-8") as fh:
    chunks = json.load(fh)["chunks"]
print(" ".join(shlex.quote(c["name"]) for c in chunks))
PY
)
bash "$ROOT/scripts/verify-release.sh" --dir "$WORK_DIR" --pubkey "$PUBKEY" --meta-only --iso "$ISO_PATH"
log "verified image ready: $ISO_PATH"
