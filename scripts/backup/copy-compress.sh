#!/bin/bash
# Note: This code is purely AI-generated.
# Stream a whole source block device into a zstd-compressed raw
# disk image on external volume, hashing both the plaintext stream and .zst file.
set -uo pipefail

S="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=resolve-paths.sh
source "$S/resolve-paths.sh"
IMG="$DEST/ai-pendrive-usb.img.zst"
LOG="$W/copy.log"
SRC="${AI_PENDRIVE_BACKUP_SRC:?set AI_PENDRIVE_BACKUP_SRC to the source block device}"
EXPECT_SIZE="$(blockdev --getsize64 "$SRC")"

echo "=== copy_compress start $(date -Is) ===" | tee "$LOG"
echo "source_size=$EXPECT_SIZE" | tee -a "$LOG"
START=$(date +%s)
sudo dd if="$SRC" bs=2M iflag=direct status=progress 2>"$W/dd-copy.stderr" \
  | tee >(sha256sum | awk '{print $1}' > "$W/raw-image.sha256.tmp") \
  | zstd -3 --check -c \
  | tee >(sha256sum | awk '{print $1}' > "$W/img-zst.sha256.tmp") \
  > "$IMG"
RC=${PIPESTATUS[*]}
END=$(date +%s)
echo "pipestatus=$RC elapsed=$((END-START))s" | tee -a "$LOG"
sync
if [ -s "$W/raw-image.sha256.tmp" ] && [ -s "$W/img-zst.sha256.tmp" ]; then
  mv "$W/raw-image.sha256.tmp" "$W/raw-image.sha256"
  mv "$W/img-zst.sha256.tmp" "$W/img-zst.sha256"
fi
SIZE=$(stat -c %s "$IMG" 2>/dev/null || echo 0)
echo "image_size=$SIZE" | tee -a "$LOG"
ls -l "$IMG" | tee -a "$LOG"
echo "raw_sha256=$(cat "$W/raw-image.sha256" 2>/dev/null)" | tee -a "$LOG"
echo "zst_sha256=$(cat "$W/img-zst.sha256" 2>/dev/null)" | tee -a "$LOG"
echo "=== copy_compress done $(date -Is) ===" | tee -a "$LOG"
