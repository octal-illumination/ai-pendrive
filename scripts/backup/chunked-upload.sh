#!/bin/bash
# Note: This code is purely AI-generated.
# Resumable chunk upload to gdrive-crypt. Each chunk is upload-stated by remote
# size match + a local .ok marker. An interrupted upload resumes with the first
# not-yet-complete chunk; rclone reuses the Drive resumable session for large
# files when retrying.
set -uo pipefail

# Use the desktop user's rclone config even when run as root via sudo.
export RCLONE_CONFIG="${RCLONE_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/rclone/rclone.conf}"

S="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=resolve-paths.sh
source "$S/resolve-paths.sh"
CH="$DEST/chunks"
LOG="$W/upload.log"
UPOK="$W/upload-state"
RLOG="$W/upload-rclone.log"

if [ "$(id -u)" -eq 0 ]; then
  echo "Refusing to run as root. Run as the desktop user; only use explicit one-time sudo with user approval when a task truly requires it." >&2
  exit 1
fi

mkdir -p "$UPOK"
: > "$LOG"
{
  echo "=== upload_chunks start $(date -Is) ==="
  echo "remote=$REMOTE/chunks"
} | tee -a "$LOG"

if ! rclone listremotes --ask-password=false 2>/dev/null | grep -qx 'gdrive-crypt:'; then
  echo "rclone remote gdrive-crypt not found in $RCLONE_CONFIG" | tee -a "$LOG"
  exit 1
fi

remote_size() {
  rclone lsl "$1" 2>/dev/null | awk 'NR==1{print $1}'
}

SKIPPED=0
FAILED=0
for f in "$CH"/chunk-*.raw.zst; do
  base=$(basename "$f")
  n="${base#chunk-}"
  n="${n%.raw.zst}"
  [ -f "$CH/chunk-$n.raw.zst.size" ] || { echo "chunk=$n missing size file, abort" | tee -a "$LOG"; exit 1; }
  exp=$(cat "$CH/chunk-$n.raw.zst.size")
  rpath="$REMOTE/chunks/$base"

  if [ -f "$UPOK/$n.ok" ] || [ "$(remote_size "$rpath")" = "$exp" ]; then
    [ -f "$UPOK/$n.ok" ] || echo "$exp $(date -Is)" > "$UPOK/$n.ok"
    SKIPPED=$((SKIPPED + 1))
    echo "chunk=$n state=skip size=$exp $(date -Is)" >> "$LOG"
    continue
  fi

  ok=0
  for attempt in 1 2 3; do
    echo "=== chunk $n upload attempt $attempt $(date -Is) size=$exp ===" >> "$RLOG"
    if rclone copyto "$f" "$rpath" --drive-chunk-size 64M --transfers 1 \
        --retries 3 --low-level-retries 10 --stats 30s \
        --log-file "$RLOG" --log-level INFO 2>>"$LOG"; then
      rs=$(remote_size "$rpath")
      if [ "$rs" = "$exp" ]; then
        echo "$exp $(date -Is)" > "$UPOK/$n.ok"
        echo "chunk=$n state=ok attempt=$attempt size=$exp sha=$(cat "$CH/chunk-$n.raw.zst.sha256") $(date -Is)" | tee -a "$LOG"
        ok=1
        break
      fi
      echo "chunk=$n attempt=$attempt remote_size_mismatch remote=$rs exp=$exp $(date -Is)" | tee -a "$LOG"
    else
      echo "chunk=$n attempt=$attempt FAILED rclone rc=$? $(date -Is)" | tee -a "$LOG"
    fi
    sleep 10
  done
  if [ "$ok" -ne 1 ]; then FAILED=1; break; fi
done

if [ "$FAILED" -ne 0 ]; then
  echo "=== upload_chunks aborted $(date -Is) ===" | tee -a "$LOG"
  exit 1
fi
echo "uploaded_ok=$(ls "$UPOK"/*.ok 2>/dev/null | wc -l) skipped=$SKIPPED" | tee -a "$LOG"
echo "=== upload_chunks done $(date -Is) ===" | tee -a "$LOG"
