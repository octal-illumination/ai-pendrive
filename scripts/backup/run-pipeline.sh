#!/bin/bash
# Note: This code is purely AI-generated.
# Whole-pipeline orchestrator: chunked copy -> external-volume verify -> chunk upload
# -> gdrive verify -> finalize. Every stage is resumable, so re-running this
# script after any interruption continues where it left off (skipping stages
# that already logged success and skipping already-complete chunks).
set -uo pipefail

# The backup pipeline may be launched via sudo (for block-device access), but the
# rclone remotes live in the desktop user's config, not /root/.config.
export RCLONE_CONFIG="${RCLONE_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/rclone/rclone.conf}"

S="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=resolve-paths.sh
source "$S/resolve-paths.sh"
PLOG="$W/pipeline.log"

if [ "$(id -u)" -eq 0 ]; then
  echo "Refusing to run as root. Run as the desktop user; only use explicit one-time sudo with user approval when a task truly requires it." >&2
  exit 1
fi

log() { echo "$(date -Is) $*" | tee -a "$PLOG"; }

mkdir -p "$W"
log "=== pipeline start ==="

# 1. copy/compress (resumable per chunk)
if grep -q "=== copy_compress done" "$W/copy.log" 2>/dev/null && [ -s "$W/raw-image.sha256" ]; then
  log "stage copy: already done, skipping"
else
  log "stage copy: starting"
  bash "$S/chunked-copy.sh" || { log "stage copy FAILED"; exit 1; }
  log "stage copy: done"
fi

# 2. external-volume verify (per-chunk + global raw sha)
if grep -q "VERIFY OK" "$W/verify-passport.log" 2>/dev/null; then
  log "stage verify: already done, skipping"
else
  log "stage verify: starting"
  bash "$S/verify-passport.sh" || { log "stage verify-external FAILED"; exit 1; }
  log "stage verify: done"
fi

# 3. upload chunks to gdrive-crypt (resumable per chunk)
if grep -q "=== upload_chunks done" "$W/upload.log" 2>/dev/null; then
  log "stage upload: already done, skipping"
else
  log "stage upload: starting"
  bash "$S/chunked-upload.sh" || { log "stage upload FAILED"; exit 1; }
  log "stage upload: done"
fi

# 4. verify gdrive copy (streams from remote)
if grep -q "VERIFY OK" "$W/verify-gdrive.log" 2>/dev/null; then
  log "stage verify-gdrive: already done, skipping"
else
  log "stage verify-gdrive: starting"
  bash "$S/verify-gdrive.sh" || { log "stage verify-gdrive FAILED"; exit 1; }
  log "stage verify-gdrive: done"
fi

# 5. finalize manifest / restore.sh / RESTORE.md + small-file uploads
if [ -s "$W/.finalized" ] && [ -f "$DEST/manifest.json" ]; then
  log "stage finalize: already done, skipping"
else
  log "stage finalize: starting"
  python3 "$S/finalize.py" || { log "stage finalize FAILED"; exit 1; }
  echo "$(date -Is) finalized" > "$W/.finalized"
  log "stage finalize: done"
fi

log "=== pipeline done ==="
