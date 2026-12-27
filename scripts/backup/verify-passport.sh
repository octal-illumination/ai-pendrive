#!/bin/bash
# Note: This code is purely AI-generated.
# Verify the chunked backup on external volume: compressed sha + size, decompressed
# sha + size per chunk, plus the global raw image sha256 over all chunks.
set -uo pipefail

S="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=resolve-paths.sh
source "$S/resolve-paths.sh"
CH="$DEST/chunks"
LOG="$W/verify-passport.log"
RAW_TOTAL="${AI_PENDRIVE_RAW_BYTES:-$(cat "$DEST/raw-image.size" 2>/dev/null || true)}"
[[ "$RAW_TOTAL" =~ ^[0-9]+$ ]] || { echo "missing raw-image.size; set AI_PENDRIVE_RAW_BYTES" >&2; exit 1; }
all_zero() { [[ ! "$1" =~ [1-9] ]]; }

if [ "$(id -u)" -eq 0 ]; then
  echo "Refusing to run as root. Run as the desktop user; only use explicit one-time sudo with user approval when a task truly requires it." >&2
  exit 1
fi

: > "$LOG"
echo "=== verify_external start $(date -Is) ===" | tee -a "$LOG"

FAIL=0
NOK=0
total_raw=0
total_zst=0
for f in "$CH"/chunk-*.raw.zst; do
  base=$(basename "$f")
  n="${base#chunk-}"
  n="${n%.raw.zst}"
  exp_raw=$(cat "$CH/chunk-$n.raw.size")
  exp_zst=$(cat "$CH/chunk-$n.raw.zst.size")
  exp_rsha=$(cat "$CH/chunk-$n.raw.sha256")
  exp_zsha=$(cat "$CH/chunk-$n.raw.zst.sha256")

  act_zst=$(stat -c %s "$f")
  act_zsha=$(sha256sum "$f" | awk '{print $1}')
  zstd -dc "$f" 2>>"$LOG" | tee >(wc -c | awk '{print $1}' > "$W/.vp_rawsize.tmp") | sha256sum | awk '{print $1}' > "$W/.vp_rawsha.tmp"
  rc=${PIPESTATUS[*]}
  for _ in $(seq 1 200); do [ -s "$W/.vp_rawsha.tmp" ] && [ -s "$W/.vp_rawsize.tmp" ] && break; sleep 0.05; done
  act_rsha=$(cat "$W/.vp_rawsha.tmp" 2>/dev/null || echo MISSING)
  act_raw=$(cat "$W/.vp_rawsize.tmp" 2>/dev/null || echo 0)
  rm -f "$W/.vp_rawsha.tmp" "$W/.vp_rawsize.tmp"

  ok=1
  all_zero "$rc" || ok=0
  [ "$act_zst" = "$exp_zst" ] || ok=0
  [ "$act_zsha" = "$exp_zsha" ] || ok=0
  [ "$act_raw" = "$exp_raw" ] || ok=0
  [ "$act_rsha" = "$exp_rsha" ] || ok=0
  if [ "$ok" -eq 1 ]; then
    NOK=$((NOK + 1))
    total_raw=$((total_raw + act_raw))
    total_zst=$((total_zst + act_zst))
    echo "verify passport chunk=$n state=ok raw=$act_raw zst=$act_zst $(date -Is)" | tee -a "$LOG"
  else
    FAIL=1
    echo "verify passport chunk=$n state=FAIL rc=[$rc] raw=$act_raw/$exp_raw zst=$act_zst/$exp_zst rsha=$act_rsha/$exp_rsha zsha=$act_zsha/$exp_zsha $(date -Is)" | tee -a "$LOG"
  fi
done

if [ "$FAIL" -eq 0 ] && [ "$total_raw" -eq "$RAW_TOTAL" ]; then
  echo "nchunks_ok=$NOK raw_bytes=$total_raw compressed_bytes=$total_zst" | tee -a "$LOG"
  # Global raw sha256 over concatenated decompressed chunks
  before=$(date +%s)
  {
    for f in "$CH"/chunk-*.raw.zst; do zstd -dc "$f" || exit 1; done
  } | sha256sum | awk '{print $1}' > "$W/.vp_full.tmp"
  rc=${PIPESTATUS[*]}
  act_full=$(cat "$W/.vp_full.tmp" 2>/dev/null || echo MISSING)
  rm -f "$W/.vp_full.tmp"
  exp_full=$(cat "$W/raw-image.sha256" 2>/dev/null | awk '{print $1}')
  echo "raw sha256 $act_full (expected $exp_full) full_hash_secs=$(( $(date +%s) - before ))" | tee -a "$LOG"
  if all_zero "$rc" && [ "$act_full" = "$exp_full" ] && [ -n "$exp_full" ]; then
    echo "VERIFY OK (passport chunks: $NOK chunks, raw $total_raw bytes, zst $total_zst bytes, raw sha256 $act_full)" | tee -a "$LOG"
    exit 0
  fi
  echo "VERIFY FAILED: global raw sha256 mismatch (rc=[$rc])" | tee -a "$LOG"
  exit 1
fi
echo "VERIFY FAILED: $FAIL fail, raw total $total_raw / $RAW_TOTAL" | tee -a "$LOG"
exit 1
