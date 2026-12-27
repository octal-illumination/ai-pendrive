#!/usr/bin/env bash
# Note: This code is purely AI-generated.
# restore.sh - restore the ai-pendrive-usb whole-disk backup
#              to a USB/block device, or verify the chunked archive without writing.
#
# The archive is __NCHUNKS__ independently zstd-compressed chunks (512 MiB raw each,
# last chunk smaller), each with its own compressed + decompressed sha256:
#   raw size    : __RAW_SIZE__ bytes (raw disk image)
#   raw sha256  : __RAW_SHA__
#   zst total   : __COMP_SIZE__ bytes (sum of chunks)
#   chunks      : __NCHUNKS__ files in chunks/chunk-NNN.raw.zst
#   gdrive root : __REMOTE_ROOT__
#
# Usage:
#   ./restore.sh /dev/sdX [--gdrive|--local|--dir PATH] [--yes] [--readback]
#   ./restore.sh --verify-only [--gdrive|--local|--dir PATH]
#   ./restore.sh --help
#
# Default source: local chunks/ dir next to this script if complete (external volume),
# otherwise stream chunks from gdrive-crypt via `rclone cat`.

set -Eeuo pipefail

RAW_SIZE_EXPECTED="__RAW_SIZE__"
RAW_SHA_EXPECTED="__RAW_SHA__"
COMP_SIZE_EXPECTED="__COMP_SIZE__"
NCHUNKS=__NCHUNKS__
REMOTE_ROOT="${AI_PENDRIVE_BACKUP_REMOTE_ROOT:-__REMOTE_ROOT__}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCAL_CHUNKS_DIR="$SCRIPT_DIR/chunks"

read -r -d '' CHUNK_TABLE <<'TABLE' || true
__CHUNK_TABLE__
TABLE

SOURCE_MODE="auto"
SOURCE_DIR=""
VERIFY_ONLY=0
ASSUME_YES=0
READBACK=0
TARGET=""

usage() {
  cat <<'EOF'
Usage:
  ./restore.sh /dev/sdX [--gdrive|--local|--dir PATH] [--yes] [--readback]
  ./restore.sh --verify-only [--gdrive|--local|--dir PATH]
  ./restore.sh --help

Exactly one whole-disk target is required unless --verify-only is given.

Source selection (chunk directory containing chunk-NNN.raw.zst files):
  --local         Use ./chunks next to this script (external volume)
  --dir PATH      Use chunk dir at PATH (e.g. copied chunks elsewhere)
  --gdrive        Stream chunks from gdrive-crypt via `rclone cat` (no staging)
  (default)       auto: local ./chunks if complete, otherwise gdrive

Options:
  --verify-only   Verify every chunk (compressed+raw sha256) and the global raw sha256; do not write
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
    --dir)
      SOURCE_MODE="dir"
      [ "$#" -ge 2 ] || die "--dir requires a path"
      SOURCE_DIR="$2"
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

local_chunks_complete() {
  local n _rest f
  while read -r n _rest; do
    [ -n "${n:-}" ] || continue
    f="$LOCAL_CHUNKS_DIR/chunk-$n.raw.zst"
    [ -s "$f" ] || return 1
  done <<< "$CHUNK_TABLE"
  return 0
}

if [ "$SOURCE_MODE" = "auto" ]; then
  if local_chunks_complete; then SOURCE_MODE="local"; else SOURCE_MODE="gdrive"; fi
fi

case "$SOURCE_MODE" in
  local)
    [ -d "$LOCAL_CHUNKS_DIR" ] || die "local chunk dir not found: $LOCAL_CHUNKS_DIR"
    echo "Source: local chunks $LOCAL_CHUNKS_DIR"
    ;;
  dir)
    [ -d "$SOURCE_DIR" ] || die "chunk dir not found: $SOURCE_DIR"
    echo "Source: chunk dir $SOURCE_DIR"
    ;;
  gdrive)
    command -v rclone >/dev/null 2>&1 || die "rclone is required for --gdrive (install rclone or use --local/--dir)"
    echo "Source: rclone stream $REMOTE_ROOT/chunks (no local staging)"
    ;;
  *) die "invalid source mode: $SOURCE_MODE" ;;
esac

command -v zstd >/dev/null 2>&1 || die "zstd is required to decompress the archive"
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

chunk_source() {
  local n="$1" base="chunk-$1.raw.zst"
  local d
  case "$SOURCE_MODE" in
    local) d="$LOCAL_CHUNKS_DIR" ;;
    dir) d="$SOURCE_DIR" ;;
    gdrive)
      rclone cat "$REMOTE_ROOT/chunks/$base"
      return
      ;;
  esac
  cat "$d/$base"
}

stream_all_chunks() {
  local n rest
  while read -r n rest; do
    [ -n "${n:-}" ] || continue
    chunk_source "$n"
  done <<< "$CHUNK_TABLE"
}

if [ "$VERIFY_ONLY" -eq 1 ]; then
  echo
  echo "Verifying chunks (compressed + decompressed sha256 per chunk)..."
  FAIL=0
  NOK=0
  TOT_RAW=0
  TOT_ZST=0
  while read -r n exp_rsha exp_zsha exp_rs exp_zs; do
    [ -n "${n:-}" ] || continue
    rm -f "$TMPD"/v_*
    set +e
    chunk_source "$n" \
      | tee >(sha256sum > "$TMPD/v_z.sha") >(wc -c > "$TMPD/v_z.cnt") \
      | zstd -dc \
      | tee >(sha256sum > "$TMPD/v_r.sha") >(wc -c > "$TMPD/v_r.cnt") \
      > /dev/null
    RC=$?
    set -e
    if [ "$RC" -ne 0 ] || ! wait_nonempty "$TMPD/v_z.sha" || ! wait_nonempty "$TMPD/v_r.sha" \
       || ! wait_nonempty "$TMPD/v_z.cnt" || ! wait_nonempty "$TMPD/v_r.cnt"; then
      echo "chunk $n: FAIL (stream rc=$RC)" >&2
      FAIL=1
      continue
    fi
    az=$(awk 'NR==1{print $1}' "$TMPD/v_z.sha")
    zc=$(awk 'NR==1{print $1}' "$TMPD/v_z.cnt")
    ar=$(awk 'NR==1{print $1}' "$TMPD/v_r.sha")
    rc=$(awk 'NR==1{print $1}' "$TMPD/v_r.cnt")
    if [ "$az" = "$exp_zsha" ] && [ "$zc" = "$exp_zs" ] && [ "$ar" = "$exp_rsha" ] && [ "$rc" = "$exp_rs" ]; then
      NOK=$((NOK + 1))
      TOT_RAW=$((TOT_RAW + rc))
      TOT_ZST=$((TOT_ZST + zc))
      echo "chunk $n: OK"
    else
      echo "chunk $n: FAIL (zst $zc/$exp_zs sha $az/$exp_zsha; raw $rc/$exp_rs sha $ar/$exp_rsha)" >&2
      FAIL=1
    fi
  done <<< "$CHUNK_TABLE"

  [ "$FAIL" -eq 0 ] || die "chunk verification FAILED - do not trust this restore"
  [ "$TOT_RAW" = "$RAW_SIZE_EXPECTED" ] || die "raw total $TOT_RAW != expected $RAW_SIZE_EXPECTED"
  [ "$TOT_ZST" = "$COMP_SIZE_EXPECTED" ] || die "zst total $TOT_ZST != expected $COMP_SIZE_EXPECTED"

  echo
  echo "Streaming all decompressed chunks for global raw sha256..."
  set +e
  stream_all_chunks | zstd -dc | tee >(sha256sum > "$RAW_HASH_FILE") >(wc -c > "$RAW_COUNT_FILE") | wc -c > /dev/null
  RC=$?
  set -e
  [ "$RC" -eq 0 ] || die "global raw stream failed (rc=$RC)"
  wait_nonempty "$RAW_HASH_FILE" || die "global raw hash did not complete"
  wait_nonempty "$RAW_COUNT_FILE" || die "global raw byte count did not complete"
  RAW_SHA="$(awk 'NR==1{print $1}' "$RAW_HASH_FILE")"
  RAW_BYTES="$(awk 'NR==1{print $1}' "$RAW_COUNT_FILE")"
  echo "raw bytes : $RAW_BYTES / expected $RAW_SIZE_EXPECTED"
  echo "raw sha256: $RAW_SHA"
  [ "$RAW_BYTES" = "$RAW_SIZE_EXPECTED" ] || die "raw size mismatch"
  [ "$RAW_SHA" = "$RAW_SHA_EXPECTED" ] || die "raw sha256 mismatch"
  echo "VERIFY OK: $NOK chunks, archive decompresses byte-for-byte to the expected raw disk image."
  exit 0
fi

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

echo
echo "Streaming (chunk concat + zstd decompression + hashing) from source..."
START_TS="$(date +%s)"
set +e
stream_all_chunks \
  | tee >(sha256sum > "$COMP_HASH_FILE") >(wc -c > "$COMP_COUNT_FILE") \
  | zstd -dc \
  | tee >(sha256sum > "$RAW_HASH_FILE") >(wc -c > "$RAW_COUNT_FILE") \
  | "${PRIV[@]}" dd of="$TARGET_REAL" bs=4M conv=fsync iflag=fullblock status=progress
STREAM_RC=$?
set -e
END_TS="$(date +%s)"
[ "$STREAM_RC" -eq 0 ] || die "stream/decompress/write pipeline failed (rc=$STREAM_RC)"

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
echo "compressed sha256: $COMP_SHA (chunked stream, informational)"
echo "raw bytes        : $RAW_BYTES / expected $RAW_SIZE_EXPECTED"
echo "raw sha256       : $RAW_SHA"
echo "elapsed          : ${ELAPSED}s"

FAIL=0
[ "$COMP_BYTES" = "$COMP_SIZE_EXPECTED" ] || { echo "FAIL: compressed size mismatch" >&2; FAIL=1; }
[ "$RAW_BYTES" = "$RAW_SIZE_EXPECTED" ]  || { echo "FAIL: raw size mismatch" >&2; FAIL=1; }
[ "$RAW_SHA" = "$RAW_SHA_EXPECTED" ]     || { echo "FAIL: raw sha256 mismatch" >&2; FAIL=1; }
[ "$FAIL" -eq 0 ] || die "archive verification FAILED - do not trust this restore"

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
  echo "Stream integrity verified (decompressed sha256 + sizes; chunk hashes verified separately by --verify-only)."
  echo "Optional: re-run with --readback to verify the target device on-disk hash, or run:"
  echo "  ${PRIV[*]} dd if=$TARGET_REAL bs=2M bs=2M iflag=count_bytes count=$RAW_SIZE_EXPECTED iflag=direct status=progress | sha256sum"
fi
