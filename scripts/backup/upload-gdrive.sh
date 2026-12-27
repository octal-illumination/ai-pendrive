#!/bin/bash
# Note: This code is purely AI-generated.
# Stream the verified compressed image from external volume to gdrive-crypt via
# rclone rcat (no local VM storage staging).
set -uo pipefail

# Use the desktop user's rclone config even when run as root via sudo.
export RCLONE_CONFIG="${RCLONE_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/rclone/rclone.conf}"

S="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=resolve-paths.sh
source "$S/resolve-paths.sh"
IMG="$DEST/ai-pendrive-usb.img.zst"
REMOTE_ROOT="$REMOTE"
REMOTE_IMG="$REMOTE_ROOT/ai-pendrive-usb.img.zst"
LOG="$W/upload.log"
SIZE=$(stat -c %s "$IMG")
EXPECTED_SHA=$(awk '{print $1}' "$W/img-zst.sha256")

if [ "$(id -u)" -eq 0 ]; then
  echo "Refusing to run as root. Run as the desktop user; only use explicit one-time sudo with user approval when a task truly requires it." >&2
  exit 1
fi

{
  echo "=== upload start $(date -Is) ==="
  echo "src=$IMG size=$SIZE expected_sha256=$EXPECTED_SHA var=$REMOTE_IMG"
} | tee "$LOG"

ATTEMPT=1
while [ "$ATTEMPT" -le 3 ]; do
  echo "--- attempt $ATTEMPT $(date -Is) ---" | tee -a "$LOG"
  rm -f "$W/upload-stream.sha256"
  set +e
  cat "$IMG" \
    | tee >(sha256sum | awk '{print $1}' > "$W/upload-stream.sha256") \
    | rclone rcat --size "$SIZE" --drive-chunk-size 64M \
        --log-file "$W/upload-rclone.log" --log-level INFO --stats 30s \
        "$REMOTE_IMG" 2>>"$LOG"
  PS=("${PIPESTATUS[@]}")
  set -e
  RC="${PS[*]}"
  GOT_SHA=$(awk 'NR==1{print $1}' "$W/upload-stream.sha256" 2>/dev/null || true)
  echo "attempt=$ATTEMPT pipestatus=[$RC] stream_sha256=$GOT_SHA $(date -Is)" | tee -a "$LOG"
  if [ "$RC" = "0 0 0" ] && [ "$GOT_SHA" = "$EXPECTED_SHA" ]; then
    echo "=== upload OK $(date -Is) ===" | tee -a "$LOG"
    exit 0
  fi
  echo "attempt $ATTEMPT failed (rc=[$RC] sha=$GOT_SHA); removing any partial remote object and retrying" | tee -a "$LOG"
  rclone deletefile "$REMOTE_IMG" 2>/dev/null || true
  ATTEMPT=$((ATTEMPT + 1))
  sleep 5
done

echo "=== upload FAILED after 3 attempts $(date -Is) ===" | tee -a "$LOG"
exit 1
