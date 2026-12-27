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
while [[ $# -gt 0 ]]; do
  case "$1" in
    --device) DEVICE="${2:?}"; shift 2 ;;
    --iso) ISO="${2:?}"; shift 2 ;;
    --sha256) EXPECTED_SHA="${2:?}"; shift 2 ;;
    --yes-destroy-device) CONFIRM=1; shift ;;
    *) die "unknown argument: $1" ;;
  esac
done
[[ -n "$DEVICE" && -n "$ISO" && "$CONFIRM" -eq 1 ]] \
  || die "usage: write-usb.sh --device /dev/sdX --iso FILE [--sha256 HASH] --yes-destroy-device"
require_cmd lsblk sha256sum dd sync
require_file "$ISO"
[[ "$DEVICE" =~ ^/dev/[A-Za-z0-9._-]+$ ]] || die "device must be a /dev block path"
[[ -b "$DEVICE" ]] || die "not a block device: $DEVICE"
if [[ -n "$EXPECTED_SHA" ]]; then
  ACTUAL_SHA="$(file_sha256 "$ISO")"
  [[ "$ACTUAL_SHA" == "$EXPECTED_SHA" ]] || die "ISO SHA-256 does not match --sha256"
  log "ISO hash verified"
fi
log "target device: $DEVICE"
lsblk -o NAME,SIZE,MODEL,TRAN "$DEVICE" >&2
dd if="$ISO" of="$DEVICE" bs=4M status=progress conv=fsync
sync
log "write complete: $DEVICE"
