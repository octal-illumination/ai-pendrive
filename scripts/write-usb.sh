#!/bin/bash
# Note: This code is purely AI-generated.
# Write a verified ISO to an explicit block device; never guess a target.

set -euo pipefail
# shellcheck source=build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/build/common.sh"

DEVICE=""
ISO=""
EXPECTED_SHA=""
CONFIRM=0
PERSIST_SIZE=""
PERSIST_KEY=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --device) DEVICE="${2:?}"; shift 2 ;;
    --iso) ISO="${2:?}"; shift 2 ;;
    --sha256) EXPECTED_SHA="${2:?}"; shift 2 ;;
    --with-persistence)
      PERSIST_SIZE="${2:?}"
      [[ "$PERSIST_SIZE" == "rest" || "$PERSIST_SIZE" =~ ^[0-9]+[KMG]$ ]] \
        || die "invalid --with-persistence size: $PERSIST_SIZE"
      shift 2 ;;
    --persistence-key) PERSIST_KEY="${2:?}"; shift 2 ;;
    --yes-destroy-device) CONFIRM=1; shift ;;
    *) die "unknown argument: $1" ;;
  esac
done
[[ -n "$DEVICE" && -n "$ISO" ]] \
  || die "usage: write-usb.sh --device /dev/sdX --iso FILE [--sha256 HASH] [--with-persistence rest|8G] [--persistence-key FILE] [--yes-destroy-device]"
require_cmd lsblk sha256sum stat dd sync readlink
require_file "$ISO"
if [[ -n "$PERSIST_KEY" ]]; then
  require_file "$PERSIST_KEY"
fi
if [[ -n "$EXPECTED_SHA" ]]; then
  ACTUAL_SHA="$(file_sha256 "$ISO")"
  [[ "$ACTUAL_SHA" == "$EXPECTED_SHA" ]] || die "ISO SHA-256 does not match --sha256"
  log "ISO hash verified"
fi
[[ "$DEVICE" == /dev/* && "$DEVICE" != *..* ]] || die "device must be a /dev block path"
DEVICE="$(readlink -f -- "$DEVICE" 2>/dev/null || true)"
[[ -n "$DEVICE" && "$DEVICE" == /dev/* ]] || die "device must resolve to a /dev block path"
[[ -b "$DEVICE" ]] || die "not a block device: $DEVICE"
DEV_TYPE="$(lsblk -ndo TYPE "$DEVICE" | head -1 | tr -d '[:space:]')"
case "$DEV_TYPE" in
  disk|loop) ;;
  *) die "refusing target type '${DEV_TYPE:-unknown}' (must be an entire disk or loop device): $DEVICE" ;;
esac
if lsblk -nr -o MOUNTPOINT "$DEVICE" | grep -q '[^[:space:]]'; then
  die "refusing mounted device or device with mounted partitions: $DEVICE"
fi
ISO_BYTES="$(stat -c%s "$ISO")"
DEV_BYTES="$(lsblk -bndo SIZE "$DEVICE" | head -1 | tr -d '[:space:]')"
[[ "$DEV_BYTES" =~ ^[0-9]+$ ]] || die "cannot determine target device size: $DEVICE"
(( DEV_BYTES >= ISO_BYTES )) || die "target device is smaller than ISO: $DEVICE"
if [[ -n "$PERSIST_SIZE" ]]; then
  (( DEV_BYTES - ISO_BYTES >= 268435456 )) \
    || die "target has less than 256 MiB free after the ISO for persistence"
fi
lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN,TYPE "$DEVICE" >&2
if [[ "$CONFIRM" -ne 1 ]]; then
  [[ -t 0 ]] || die "non-interactive write requires --yes-destroy-device"
  printf 'This will permanently overwrite %s.\nType "WRITE %s" to continue: ' "$DEVICE" "$DEVICE" >&2
  IFS= read -r REPLY || REPLY=""
  [[ "$REPLY" == "WRITE $DEVICE" ]] || die "confirmation failed; no write performed"
fi
log "writing $ISO to $DEVICE"
dd if="$ISO" of="$DEVICE" bs=4M status=progress conv=fsync
sync
log "write complete: $DEVICE"
if [[ -n "$PERSIST_SIZE" ]]; then
  P_ARGS=(--target "$DEVICE" --size "$PERSIST_SIZE" --yes-destroy-target)
  [[ -n "$PERSIST_KEY" ]] && P_ARGS+=(--key-file "$PERSIST_KEY")
  bash "$ROOT/scripts/build/partition-usb.sh" "${P_ARGS[@]}"
fi
