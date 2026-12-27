#!/usr/bin/env bash
# Note: This code is purely AI-generated.
# restore.sh - restore the ai-pendrive-usb whole-disk backup
#              to a USB/block device, or verify the backup archive without writing.
#
# The archive is a zstd-compressed raw image of the source whole disk:
#   raw size    : __RAW_SIZE__ bytes (raw disk image)
#   raw sha256  : __RAW_SHA__
#   zst size    : __COMP_SIZE__ bytes
#   zst sha256  : __COMP_SHA__
#   gdrive root : __REMOTE_ROOT__
#
# Usage:
#   ./restore.sh /dev/sdX [--gdrive|--local|--file PATH] [--yes] [--readback]
#   ./restore.sh --verify-only [--gdrive|--local|--file PATH]
#   ./restore.sh --help
#
# Default source: if ai-pendrive-usb.img.zst exists next to this script (the
# external volume copy), use it; otherwise stream from gdrive-crypt via rclone.

set -Eeuo pipefail

RAW_SIZE_EXPECTED="__RAW_SIZE__"
RAW_SHA_EXPECTED="__RAW_SHA__"
COMP_SIZE_EXPECTED="__COMP_SIZE__"
COMP_SHA_EXPECTED="__COMP_SHA__"
IMAGE_NAME="ai-pendrive-usb.img.zst"
REMOTE_ROOT="${AI_PENDRIVE_BACKUP_REMOTE_ROOT:-__REMOTE_ROOT__}"
REMOTE_IMG="$REMOTE_ROOT/$IMAGE_NAME"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

SOURCE_MODE="auto"
VERIFY_ONLY=0
ASSUME_YES=0
READBACK=0
TARGET=""
SOURCE_FILE=""

usage() {
  cat <<'EOF'
Usage:
  ./restore.sh /dev/sdX [--gdrive|--local|--file PATH] [--yes] [--readback]
  ./restore.sh --verify-only [--gdrive|--local|--file PATH]
  ./restore.sh --help

Exactly one whole-disk target is required unless --verify-only is given.

Source selection:
  --local         Use ai-pendrive-usb.img.zst next to this script (external volume)
  --gdrive        Stream from gdrive-crypt via `rclone cat` (no local staging)
  --file PATH     Use a local .img.zst file at PATH
  (default)       auto: local sibling if present, otherwise gdrive

Options:
  --verify-only   Stream/verify the archive hashes and sizes; do not write a device
  --yes, -y       Skip the interactive "Type YES" overwrite confirmation
  --readback      After writing, read the target back and verify its sha256
  -h, --help      Show this help

Safety:
  The target must be a whole block device (TYPE=disk), not a partition, must
  be unmounted (including all partitions), and must be at least as large as the
  source (__RAW_SIZE__ bytes). ALL data on the target will be overwritten.
EOF
}

die() { echo "ERROR: $*" >&2; exit 1; }

while [ "$#" -gt 0 ]; do
  case "$1" in
    --gdrive) SOURCE_MODE="gdrive"; shift ;;
    --local) SOURCE_MODE="local"; shift ;;
    --file)
      SOURCE_MODE="file"
      [ "$#" -ge 2 ] || die "--file requires a path"
      SOURCE_FILE="$2"
      shift 2 ;;
    --verify-only) VERIFY_ONLY=1; shift ;;
    --yes|-y) ASSUME_YES=1; shift ;;
    --readback) READBACK=1; shift ;;
    -h|--help) usage; exit 0 ;;
    --) shift; break ;;
    -*) echo "Unknown option: $1" >&2; usage; exit 2 ;;
    *)
      [ -z "$TARGET" ] || { echo "Unexpected extra argument: $1" >&2; usage; exit 2; }
      TARGET="$1"; shift ;;
  esac
done
if [ "$#" -gt 0 ]; then
  [ -z "$TARGET" ] || { echo "Unexpected extra argument: $1" >&2; usage; exit 2; }
  TARGET="$1"; shift
fi

# Resolve source mode
if [ "$SOURCE_MODE" = "auto" ]; then
  if [ -f "$SCRIPT_DIR/$IMAGE_NAME" ]; then
    SOURCE_MODE="local"
  else
    SOURCE_MODE="gdrive"
  fi
fi

case "$SOURCE_MODE" in
  local)
    SOURCE_FILE="$SCRIPT_DIR/$IMAGE_NAME"
    [ -f "$SOURCE_FILE" ] || die "local image not found: $SOURCE_FILE"
    SRC_CMD=(cat "$SOURCE_FILE")
    echo "Source: local file $SOURCE_FILE"
    ;;
  file)
    [ -f "$SOURCE_FILE" ] || die "image file not found: $SOURCE_FILE"
    SRC_CMD=(cat "$SOURCE_FILE")
    echo "Source: file $SOURCE_FILE"
    ;;
  gdrive)
    command -v rclone >/dev/null 2>&1 || die "rclone is required for --gdrive (install rclone or use --local/--file)"
    SRC_CMD=(rclone cat "$REMOTE_IMG")
    echo "Source: rclone stream $REMOTE_IMG (no local staging)"
    ;;
  *) die "invalid source mode: $SOURCE_MODE" ;;
esac

command -v zstd >/dev/null 2>&1 || die "zstd is required to decompress the image"
command -v sha256sum >/dev/null 2>&1 || die "sha256sum is required"

PRIV=()
if [ "$(id -u)" -ne 0 ]; then
  command -v sudo >/dev/null 2>&1 || die "root is required (sudo not found)"
  PRIV=(sudo)
fi

TMPBASE="$SCRIPT_DIR/tmp"
mkdir -p "$TMPBASE"
TMPD="$(mktemp -d "$TMPBASE/sandisk-restore.XXXXXX")"
trap 'rm -rf "$TMPD"' EXIT
COMP_HASH_FILE="$TMPD/comp.sha"
COMP_COUNT_FILE="$TMPD/comp.count"
RAW_HASH_FILE="$TMPD/raw.sha"
RAW_COUNT_FILE="$TMPD/raw.count"

wait_nonempty() {
  local f="$1" i=0
  while [ "$i" -lt 400 ]; do
    [ -s "$f" ] && return 0
    sleep 0.05
    i=$((i + 1))
  done
  [ -s "$f" ]
}

if [ "$VERIFY_ONLY" -ne 1 ]; then
  [ -n "$TARGET" ] || { usage; die "target block device is required (or use --verify-only)"; }
  TARGET="${TARGET%/}"
  [ -b "$TARGET" ] || die "target is not a block device: $TARGET"
  TARGET_REAL="$(readlink -f "$TARGET")"
  TARGET_TYPE="$(lsblk -dn -o TYPE "$TARGET_REAL" 2>/dev/null | head -1 | tr -d '[:space:]')"
  [ "$TARGET_TYPE" = "disk" ] || die "target must be a whole disk (lsblk TYPE=disk), got '${TARGET_TYPE:-unknown}' for $TARGET_REAL (do not target a partition)"

  if grep -qE "^${TARGET_REAL}([0-9]|p[0-9]+)?[[:space:]]" /proc/mounts; then
    die "$TARGET_REAL or one of its partitions is mounted - unmount it first"
  fi
  if lsblk -nr -o MOUNTPOINT "$TARGET_REAL" 2>/dev/null | grep -q '[^[:space:]]'; then
    die "$TARGET_REAL or one of its partitions is mounted - unmount it first"
  fi
  if [ -r /proc/swaps ] && grep -qE "^${TARGET_REAL}" /proc/swaps; then
    die "$TARGET_REAL is in use as swap"
  fi

  TARGET_SIZE="$("${PRIV[@]}" blockdev --getsize64 "$TARGET_REAL" 2>/dev/null || echo 0)"
  [ "$TARGET_SIZE" -ge "$RAW_SIZE_EXPECTED" ] || die "target $TARGET_REAL is too small: ${TARGET_SIZE} bytes < required ${RAW_SIZE_EXPECTED} bytes"

  echo
  echo "TARGET TO OVERWRITE COMPLETELY:"
  lsblk -d -o NAME,SIZE,MODEL,SERIAL,TRAN "$TARGET_REAL" 2>/dev/null || true
  echo "Target size : $TARGET_SIZE bytes"
  echo "Image writes: $RAW_SIZE_EXPECTED bytes to the start of $TARGET_REAL"
  if [ "$TARGET_SIZE" -ne "$RAW_SIZE_EXPECTED" ]; then
    echo "WARNING: target size differs from source size ($RAW_SIZE_EXPECTED)."
    echo "         The exact source disk image (MBR + both partitions) is written to the first $RAW_SIZE_EXPECTED bytes."
    echo "         Any existing partition table/data beyond that offset on a larger target is not touched."
  fi
  echo "This destroys all current data on $TARGET_REAL."
  echo
  if [ "$ASSUME_YES" -ne 1 ]; then
    read -r -p "Type YES (uppercase) to continue: " ANSWER
    [ "$ANSWER" = "YES" ] || die "aborted by user"
  fi
fi

run_stream() {
  # Stream source -> compressed sha/count -> zstd -> raw sha/count -> sink.
  # `tee` process substitutions write hash/count files; they finish at EOF.
  if [ "$VERIFY_ONLY" -eq 1 ]; then
    "${SRC_CMD[@]}" \
      | tee >(sha256sum > "$COMP_HASH_FILE") >(wc -c > "$COMP_COUNT_FILE") \
      | zstd -dc \
      | tee >(sha256sum > "$RAW_HASH_FILE") >(wc -c > "$RAW_COUNT_FILE") \
      | wc -c > /dev/null
  else
    "${SRC_CMD[@]}" \
      | tee >(sha256sum > "$COMP_HASH_FILE") >(wc -c > "$COMP_COUNT_FILE") \
      | zstd -dc \
      | tee >(sha256sum > "$RAW_HASH_FILE") >(wc -c > "$RAW_COUNT_FILE") \
      | "${PRIV[@]}" dd of="$TARGET_REAL" bs=4M conv=fsync iflag=fullblock status=progress
  fi
}

echo
echo "Streaming (zstd decompression + hashing) from source..."
START_TS="$(date +%s)"
set +e
run_stream
STREAM_RC=$?
set -e
END_TS="$(date +%s)"

if [ "$STREAM_RC" -ne 0 ]; then
  die "stream/decompress/write pipeline failed (rc=$STREAM_RC)"
fi

wait_nonempty "$COMP_HASH_FILE" || die "compressed-stream hash did not complete"
wait_nonempty "$COMP_COUNT_FILE" || die "compressed-stream byte count did not complete"
wait_nonempty "$RAW_HASH_FILE" || die "decompressed-stream hash did not complete"
wait_nonempty "$RAW_COUNT_FILE" || die "decompressed-stream byte count did not complete"

COMP_SHA="$(awk 'NR==1{print $1}' "$COMP_HASH_FILE")"
COMP_BYTES="$(awk 'NR==1{print $1}' "$COMP_COUNT_FILE")"
RAW_SHA="$(awk 'NR==1{print $1}' "$RAW_HASH_FILE")"
RAW_BYTES="$(awk 'NR==1{print $1}' "$RAW_COUNT_FILE")"
ELAPSED=$((END_TS - START_TS))

echo
echo "compressed bytes : $COMP_BYTES / expected $COMP_SIZE_EXPECTED"
echo "compressed sha256: $COMP_SHA"
echo "raw bytes        : $RAW_BYTES / expected $RAW_SIZE_EXPECTED"
echo "raw sha256       : $RAW_SHA"
echo "elapsed          : ${ELAPSED}s"

FAIL=0
[ "$COMP_BYTES" = "$COMP_SIZE_EXPECTED" ] || { echo "FAIL: compressed size mismatch" >&2; FAIL=1; }
[ "$COMP_SHA" = "$COMP_SHA_EXPECTED" ]   || { echo "FAIL: compressed sha256 mismatch" >&2; FAIL=1; }
[ "$RAW_BYTES" = "$RAW_SIZE_EXPECTED" ]  || { echo "FAIL: raw size mismatch" >&2; FAIL=1; }
[ "$RAW_SHA" = "$RAW_SHA_EXPECTED" ]     || { echo "FAIL: raw sha256 mismatch" >&2; FAIL=1; }
[ "$FAIL" -eq 0 ] || die "archive verification FAILED - do not trust this restore"

if [ "$VERIFY_ONLY" -eq 1 ]; then
  echo "VERIFY OK: archive decompresses byte-for-byte to the expected raw disk image."
  exit 0
fi

sync
echo "RESTORE COMPLETE: $RAW_SIZE_EXPECTED bytes written to $TARGET_REAL and verified through the stream."

if [ "$READBACK" -eq 1 ]; then
  echo
  echo "Reading back target for on-disk sha256 verification (this reads $RAW_SIZE_EXPECTED bytes)..."
  READ_SHA="$("${PRIV[@]}" dd if="$TARGET_REAL" bs=2M bs=2M iflag=count_bytes count=$RAW_SIZE_EXPECTED iflag=direct status=progress 2>&2 | sha256sum | awk '{print $1}')"
  echo "target readback sha256: $READ_SHA"
  [ "$READ_SHA" = "$RAW_SHA_EXPECTED" ] || die "READBACK MISMATCH: target contents do not match the backup image"
  echo "READBACK OK: target device contents match the backup image sha256."
else
  echo "Stream integrity verified (compressed + decompressed sha256 and sizes)."
  echo "Optional: re-run with --readback to verify the target device on-disk hash, or run:"
  echo "  ${PRIV[*]} dd if=$TARGET_REAL bs=2M bs=2M iflag=count_bytes count=$RAW_SIZE_EXPECTED iflag=direct status=progress | sha256sum"
fi
