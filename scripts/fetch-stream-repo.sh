#!/bin/bash
# Note: This code is purely AI-generated.
# Stream a GitHub release's assets into one verified image without staging intermediates.

set -euo pipefail
# shellcheck source=build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/build/common.sh"

REPO=""
TAG=""
DEST_DIR=""
WORK_DIR=""
PUBKEY="$ROOT/config/signing/release-signing.pub"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo) REPO="${2:?}"; shift 2 ;;
    --tag) TAG="${2:?}"; shift 2 ;;
    --dest-dir) DEST_DIR="${2:?}"; shift 2 ;;
    --work-dir) WORK_DIR="${2:?}"; shift 2 ;;
    --pubkey) PUBKEY="${2:?}"; shift 2 ;;
    *) die "unknown argument: $1" ;;
  esac
done
[[ -n "$REPO" && -n "$TAG" && -n "$DEST_DIR" ]] \
  || die "usage: fetch-stream-repo.sh --repo OWNER/REPO --tag TAG --dest-dir DIR"
require_cmd gh python3 sha256sum
mkdir -p "$DEST_DIR"
OWN_WORK=0
if [[ -z "$WORK_DIR" ]]; then
  WORK_DIR="$(mktemp -d)"
  OWN_WORK=1
fi
mkdir -p "$WORK_DIR"
trap '[[ "$OWN_WORK" -eq 0 ]] || rm -rf -- "$WORK_DIR"' EXIT

gh release download "$TAG" --repo "$REPO" \
  --pattern manifest.json --pattern SHA256SUMS --pattern SHA256SUMS.sig \
  --dir "$WORK_DIR"
bash "$ROOT/scripts/verify-release.sh" --dir "$WORK_DIR" --pubkey "$PUBKEY" --meta-only
ISO_NAME="$(python3 - "$WORK_DIR/manifest.json" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as fh:
    print(json.load(fh)["artifact_name"])
PY
)"
ISO_PATH="$DEST_DIR/$ISO_NAME"
[[ ! -e "$ISO_PATH" ]] || die "refusing to overwrite existing image: $ISO_PATH"

python3 - "$WORK_DIR/manifest.json" "$REPO" "$TAG" "$ISO_PATH" <<'PY'
import hashlib, json, os, subprocess, sys
manifest_path, repo, tag, out_path = sys.argv[1:]
with open(manifest_path, encoding="utf-8") as fh:
    m = json.load(fh)
rel = json.loads(subprocess.check_output(
    ["gh", "api", f"repos/{repo}/releases/tags/{tag}"], text=True))
assets = {a["name"]: a["id"] for a in rel.get("assets", [])}
h = hashlib.sha256()
total = 0
try:
    with open(out_path, "wb") as out:
        for chunk in m["chunks"]:
            if chunk["name"] not in assets:
                raise SystemExit(f"missing release asset: {chunk['name']}")
            proc = subprocess.Popen(
                ["gh", "api", "-H", "Accept: application/octet-stream",
                 f"/repos/{repo}/releases/assets/{assets[chunk['name']]}"],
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
                raise SystemExit(f"gh api download failed for {chunk['name']}: {err}")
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
