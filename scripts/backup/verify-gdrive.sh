#!/bin/bash
# Note: This code is purely AI-generated.
# Verify the chunked backup on gdrive-crypt by streaming each chunk: compressed
# sha + size and decompressed sha + size per chunk, plus the global raw sha256.
# Already-verified chunks recorded in the log are skipped when resuming.
set -uo pipefail

# Use the desktop user's rclone config even when run as root via sudo.
export RCLONE_CONFIG="${RCLONE_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/rclone/rclone.conf}"

S="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=resolve-paths.sh
source "$S/resolve-paths.sh"
LOG="$W/verify-gdrive.log"
RAW_TOTAL="${AI_PENDRIVE_RAW_BYTES:-$(cat "$DEST/raw-image.size" 2>/dev/null || true)}"
[[ "$RAW_TOTAL" =~ ^[0-9]+$ ]] || { echo "missing raw-image.size; set AI_PENDRIVE_RAW_BYTES" >&2; exit 1; }
all_zero() { [[ ! "$1" =~ [1-9] ]]; }

if [ "$(id -u)" -eq 0 ]; then
  echo "Refusing to run as root. Run as the desktop user; only use explicit one-time sudo with user approval when a task truly requires it." >&2
  exit 1
fi

mkdir -p "$W"
exec 9>"$W/verify-gdrive.lock"
flock -n 9 || { echo "verify-gdrive already running"; exit 0; }
if grep -q "VERIFY OK" "$LOG" 2>/dev/null; then
  echo "gdrive verification already complete"
  exit 0
fi

declare -A DONE_RAW=() DONE_ZST=()
if [ -f "$LOG" ]; then
  while IFS= read -r line; do
    if [[ "$line" =~ ^verify\ gdrive\ chunk=([0-9]+)\ state=ok\ raw=([0-9]+)\ zst=([0-9]+) ]]; then
      n="${BASH_REMATCH[1]}"
      DONE_RAW["$n"]="${BASH_REMATCH[2]}"
      DONE_ZST["$n"]="${BASH_REMATCH[3]}"
    fi
  done < "$LOG"
fi
resuming=$(( ${#DONE_RAW[@]} > 0 ))

echo "=== verify_gdrive start $(date -Is) (resume=$resuming, cached_chunks=${#DONE_RAW[@]}) ===" | tee -a "$LOG"

FAIL=0
NOK=0
total_raw=0
total_zst=0
TMP="$W/verify-tmp"
rm -rf "$TMP"
mkdir -p "$TMP"
cleanup() { rm -rf "${TMP:-}"; }
trap cleanup EXIT

for ((i = 0; ; i++)); do
  n=$(printf "%03d" "$i")
  rs="$DEST/chunks/chunk-$n.raw.size"
  [ -f "$rs" ] || break
  exp_raw=$(cat "$rs")
  exp_zst=$(cat "$DEST/chunks/chunk-$n.raw.zst.size")
  exp_rsha=$(cat "$DEST/chunks/chunk-$n.raw.sha256")
  exp_zsha=$(cat "$DEST/chunks/chunk-$n.raw.zst.sha256")

  if [ "${DONE_RAW[$n]:-}" = "$exp_raw" ] && [ "${DONE_ZST[$n]:-}" = "$exp_zst" ]; then
    NOK=$((NOK + 1))
    total_raw=$((total_raw + exp_raw))
    total_zst=$((total_zst + exp_zst))
    continue
  fi

  rpath="$REMOTE/chunks/chunk-$n.raw.zst"
  rm -f "$TMP/rawsha" "$TMP/rawsize" "$TMP/zstsha" "$TMP/zstsize"
  rclone cat "$rpath" 2>>"$LOG" \
    | tee >(sha256sum | awk '{print $1}' > "$TMP/zstsha") >(wc -c | awk '{print $1}' > "$TMP/zstsize") \
    | zstd -dc 2>>"$LOG" \
    | tee >(sha256sum | awk '{print $1}' > "$TMP/rawsha") >(wc -c | awk '{print $1}' > "$TMP/rawsize") \
    > /dev/null
  rc=${PIPESTATUS[*]}
  for _ in $(seq 1 400); do
    [ -s "$TMP/rawsha" ] && [ -s "$TMP/rawsize" ] && [ -s "$TMP/zstsha" ] && [ -s "$TMP/zstsize" ] && break
    sleep 0.05
  done
  act_rsha=$(cat "$TMP/rawsha" 2>/dev/null || echo MISSING)
  act_raw=$(cat "$TMP/rawsize" 2>/dev/null || echo 0)
  act_zsha=$(cat "$TMP/zstsha" 2>/dev/null || echo MISSING)
  act_zst=$(cat "$TMP/zstsize" 2>/dev/null || echo 0)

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
    echo "verify gdrive chunk=$n state=ok raw=$act_raw zst=$act_zst $(date -Is)" | tee -a "$LOG"
  else
    FAIL=1
    echo "verify gdrive chunk=$n state=FAIL rc=[$rc] raw=$act_raw/$exp_raw zst=$act_zst/$exp_zst rsha=$act_rsha/$exp_rsha zsha=$act_zsha/$exp_zsha $(date -Is)" | tee -a "$LOG"
  fi
done

if [ "$FAIL" -eq 0 ] && [ "$total_raw" -eq "$RAW_TOTAL" ] && [ "$NOK" -gt 0 ]; then
  echo "=== verify_gdrive hash_pass start $(date -Is) ===" | tee -a "$LOG"
  echo "nchunks_ok=$NOK raw_bytes=$total_raw compressed_bytes=$total_zst" | tee -a "$LOG"
  before=$(date +%s)
  for ((i = 0; i < NOK; i++)); do
    n=$(printf "%03d" "$i")
    rclone cat "$REMOTE/chunks/chunk-$n.raw.zst" 2>>"$LOG" | zstd -dc 2>>"$LOG" || exit 1
  done | sha256sum | awk '{print $1}' > "$TMP/full"
  rc=${PIPESTATUS[*]}
  act_full=$(cat "$TMP/full" 2>/dev/null || echo MISSING)
  exp_full=$(cat "$W/raw-image.sha256" 2>/dev/null | awk '{print $1}')
  echo "raw sha256 $act_full (expected $exp_full) full_hash_secs=$(( $(date +%s) - before )) $(date -Is)" | tee -a "$LOG"
  if all_zero "$rc" && [ "$act_full" = "$exp_full" ] && [ -n "$exp_full" ]; then
    echo "VERIFY OK (gdrive chunks: $NOK chunks, raw $total_raw bytes, zst $total_zst bytes, raw sha256 $act_full)" | tee -a "$LOG"
    exit 0
  fi
  echo "VERIFY FAILED: global raw sha256 mismatch (rc=[$rc]) $(date -Is)" | tee -a "$LOG"
  exit 1
fi
echo "VERIFY FAILED: FAIL=$FAIL raw total $total_raw / $RAW_TOTAL chunks_ok=$NOK $(date -Is)" | tee -a "$LOG"
exit 1
