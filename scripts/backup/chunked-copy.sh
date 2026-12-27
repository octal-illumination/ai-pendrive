#!/bin/bash
# Note: This code is purely AI-generated.
# Resumable whole-disk chunked backup: source block device -> zstd chunks on external volume.
# Each chunk is an independent zstd frame with its own compressed + raw hashes
# and sizes. Re-running skips every already-completed chunk, so an interrupted
# run resumes at the first missing chunk instead of starting over.
set -uo pipefail

S="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=resolve-paths.sh
source "$S/resolve-paths.sh"
SRC="${AI_PENDRIVE_BACKUP_SRC:?set AI_PENDRIVE_BACKUP_SRC to the source block device}"
CH="$DEST/chunks"
LOG="$W/copy.log"
DDERR="$W/dd-chunk.stderr"
BS_BYTES=2097152
RAW_TOTAL="${AI_PENDRIVE_RAW_BYTES:-$(blockdev --getsize64 "$SRC" 2>/dev/null || true)}"
[[ "$RAW_TOTAL" =~ ^[0-9]+$ ]] || { echo "cannot determine raw size for $SRC" >&2; exit 1; }
TOTAL_BLOCKS=$(( (RAW_TOTAL + BS_BYTES - 1) / BS_BYTES ))
CHUNK_BLOCKS=256

if [ "$(id -u)" -eq 0 ]; then
  echo "Refusing to run as root. Run as the desktop user; only use explicit one-time sudo with user approval when a task truly requires it." >&2
  exit 1
fi
NCHUNKS=$(( (TOTAL_BLOCKS + CHUNK_BLOCKS - 1) / CHUNK_BLOCKS ))

all_zero() { [[ ! "$1" =~ [1-9] ]]; }

mkdir -p "$CH"
: > "$LOG"
{
  echo "=== copy_compress start $(date -Is) ==="
  echo "src=$SRC raw_total=$RAW_TOTAL total_blocks=$TOTAL_BLOCKS chunk_blocks=$CHUNK_BLOCKS nchunks=$NCHUNKS"
} | tee -a "$LOG"

chunk_complete() {
  local n="$1"
  local f="$CH/chunk-$n.raw.zst"
  [ -s "$f" ] && [ -s "$f.sha256" ] && [ -s "$f.size" ] \
    && [ -s "$CH/chunk-$n.raw.sha256" ] && [ -s "$CH/chunk-$n.raw.size" ]
}

wait_hash() {
  local f="$1" i=0
  while [ "$i" -lt 200 ]; do
    [ -s "$f" ] && return 0
    sleep 0.05
    i=$((i + 1))
  done
  return 1
}

SKIPPED=0
for ((i = 0; i < NCHUNKS; i++)); do
  n=$(printf "%03d" "$i")
  skip=$((i * CHUNK_BLOCKS))
  cnt=$CHUNK_BLOCKS
  if [ $((skip + cnt)) -gt "$TOTAL_BLOCKS" ]; then cnt=$((TOTAL_BLOCKS - skip)); fi
  exp_raw=$((cnt * BS_BYTES))

  if chunk_complete "$n" && [ "$(cat "$CH/chunk-$n.raw.size")" = "$exp_raw" ]; then
    SKIPPED=$((SKIPPED + 1))
    continue
  fi

  ok=0
  for attempt in 1 2 3; do
    rm -f "$CH/chunk-$n.raw.zst.tmp" "$W/.rawsha.tmp" "$W/.zstsha.tmp" \
      "$CH/chunk-$n.raw.sha256" "$CH/chunk-$n.raw.size" "$CH/chunk-$n.raw.zst.sha256" "$CH/chunk-$n.raw.zst.size"
    echo "=== chunk $n attempt $attempt $(date -Is) skip=$skip count=$cnt exp_raw=$exp_raw ===" >> "$DDERR"
    dd if="$SRC" bs=2M skip="$skip" count="$cnt" iflag=direct status=progress 2>>"$DDERR" \
      | tee >(sha256sum | awk '{print $1}' > "$W/.rawsha.tmp") \
      | zstd -3 --check -c \
      | tee >(sha256sum | awk '{print $1}' > "$W/.zstsha.tmp") \
      > "$CH/chunk-$n.raw.zst.tmp"
    rcarr=("${PIPESTATUS[@]}")
    rcstr="${rcarr[*]}"
    wait_hash "$W/.rawsha.tmp" || true
    wait_hash "$W/.zstsha.tmp" || true
    zsize=$(stat -c %s "$CH/chunk-$n.raw.zst.tmp" 2>/dev/null || echo 0)
    if all_zero "$rcstr" && [ -s "$W/.rawsha.tmp" ] && [ -s "$W/.zstsha.tmp" ] && [ "$zsize" -gt 0 ]; then
      mv "$CH/chunk-$n.raw.zst.tmp" "$CH/chunk-$n.raw.zst"
      mv "$W/.rawsha.tmp" "$CH/chunk-$n.raw.sha256"
      mv "$W/.zstsha.tmp" "$CH/chunk-$n.raw.zst.sha256"
      echo "$exp_raw" > "$CH/chunk-$n.raw.size"
      echo "$zsize" > "$CH/chunk-$n.raw.zst.size"
      sync
      echo "chunk=$n state=ok attempt=$attempt raw=$exp_raw zst=$zsize raw_sha=$(cat "$CH/chunk-$n.raw.sha256") $(date -Is)" | tee -a "$LOG"
      ok=1
      break
    fi
    echo "chunk=$n attempt=$attempt FAILED rc=[$rcstr] zsize=$zsize $(date -Is)" | tee -a "$LOG"
    rm -f "$CH/chunk-$n.raw.zst.tmp" "$W/.rawsha.tmp" "$W/.zstsha.tmp"
    sleep 5
  done
  if [ "$ok" -ne 1 ]; then
    echo "=== copy_compress aborted at chunk $n $(date -Is) ===" | tee -a "$LOG"
    exit 1
  fi
done

sync
TAB="$DEST/chunks.sha256.tmp"
: > "$TAB"
raw_total=0
zst_total=0
for ((i = 0; i < NCHUNKS; i++)); do
  n=$(printf "%03d" "$i")
  rs=$(cat "$CH/chunk-$n.raw.size")
  zs=$(cat "$CH/chunk-$n.raw.zst.size")
  rsha=$(cat "$CH/chunk-$n.raw.sha256")
  zsha=$(cat "$CH/chunk-$n.raw.zst.sha256")
  echo "$n $rsha $zsha $rs $zs" >> "$TAB"
  raw_total=$((raw_total + rs))
  zst_total=$((zst_total + zs))
done
mv "$TAB" "$DEST/chunks.sha256"
echo "chunks=$NCHUNKS skipped=$SKIPPED raw_total=$raw_total zst_total=$zst_total" | tee -a "$LOG"

# Full-disk raw sha256 over the concatenated decompressed chunks
before=$(date +%s)
{
  for ((i = 0; i < NCHUNKS; i++)); do
    n=$(printf "%03d" "$i")
    zstd -dc "$CH/chunk-$n.raw.zst" || exit 1
  done
} | tee >(wc -c | awk '{print $1}' > "$W/.fullraw.size") | sha256sum | awk '{print $1}' > "$W/.fullraw.sha"
rrc=${PIPESTATUS[*]}
wait_hash "$W/.fullraw.sha" || true
wait_hash "$W/.fullraw.size" || true
if ! all_zero "$rrc" || [ "$(cat "$W/.fullraw.size" 2>/dev/null)" != "$RAW_TOTAL" ]; then
  echo "=== full raw hash FAILED rc=[$rrc] $(date -Is) ===" | tee -a "$LOG"
  exit 1
fi
mv "$W/.fullraw.sha" "$W/raw-image.sha256"
echo "$RAW_TOTAL" > "$DEST/raw-image.size"
echo "raw_sha256=$(cat "$W/raw-image.sha256") full_hash_secs=$(( $(date +%s) - before ))" | tee -a "$LOG"
echo "=== copy_compress done $(date -Is) ===" | tee -a "$LOG"
