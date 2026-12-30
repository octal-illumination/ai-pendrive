#!/bin/bash
# Note: This code is purely AI-generated.
# Add GPT partition 2 after an ISO hybrid partition and format LUKS2+Btrfs persistence.

set -euo pipefail
# shellcheck source=common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

TARGET=""
SIZE="rest"
KEY_FILE=""
LABEL="AI_PERSISTENCE"
CONFIRM=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --target) TARGET="${2:?}"; shift 2 ;;
    --size) SIZE="${2:?}"; shift 2 ;;
    --key-file) KEY_FILE="${2:?}"; shift 2 ;;
    --label) LABEL="${2:?}"; shift 2 ;;
    --yes-destroy-target) CONFIRM=1; shift ;;
    *) die "unknown argument: $1" ;;
  esac
done
[[ -n "$TARGET" && "$CONFIRM" -eq 1 ]] \
  || die "usage: partition-usb.sh --target /dev/sdX [--size rest|8G] [--key-file FILE] --yes-destroy-target"
[[ "$SIZE" == "rest" || "$SIZE" =~ ^[0-9]+[KMG]$ ]] || die "invalid persistence size: $SIZE"
[[ "$LABEL" =~ ^[A-Za-z0-9_-]+$ ]] || die "invalid label: $LABEL"
[[ "$(id -u)" -eq 0 ]] || die "partitioning requires root (run inside isolated build env or via sudo)"
require_cmd sgdisk partprobe lsblk findmnt
[[ -b "$TARGET" ]] || die "not a block device: $TARGET"
TARGET="$(readlink -f -- "$TARGET" 2>/dev/null || true)"
[[ "$TARGET" =~ ^/dev/(sd[a-z]+|vd[a-z]+|xvd[a-z]+|nvme[0-9]+n[0-9]+|mmcblk[0-9]+|loop[0-9]+)$ ]] \
  || die "target must be a whole disk or loop device: $TARGET"
DEV_TYPE="$(lsblk -ndo TYPE "$TARGET" | head -1 | tr -d '[:space:]')"
case "$DEV_TYPE" in disk|loop) ;; *) die "refusing target type '${DEV_TYPE:-unknown}': $TARGET" ;; esac
if lsblk -nr -o MOUNTPOINT "$TARGET" | grep -q '[^[:space:]]'; then
  die "refusing mounted target or target with mounted partitions: $TARGET"
fi
sgdisk -p "$TARGET" >/dev/null 2>&1 || die "target has no GPT partition table: $TARGET"
sgdisk -i 1 "$TARGET" >/dev/null 2>&1 || die "ISO hybrid partition 1 missing: $TARGET"
if sgdisk -i 2 "$TARGET" >/dev/null 2>&1; then
  die "partition 2 already exists; refusing to replace existing persistence: $TARGET"
fi

log "adding GPT persistence partition on $TARGET size=$SIZE"
sgdisk -e "$TARGET" >/dev/null
if [[ "$SIZE" == "rest" ]]; then
  sgdisk -n 2:0:0 -t 2:8309 -c "2:$LABEL" "$TARGET" >/dev/null
else
  sgdisk -n "2:0:+$SIZE" -t 2:8309 -c "2:$LABEL" "$TARGET" >/dev/null
fi
partprobe "$TARGET" || true
if command -v udevadm >/dev/null 2>&1; then
  udevadm settle || true
fi
case "$TARGET" in
  /dev/nvme*|/dev/mmcblk*|/dev/loop*) PART_DEV="${TARGET}p2" ;;
  *) PART_DEV="${TARGET}2" ;;
esac
for _ in 1 2 3 4 5 6 7 8 9 10; do
  [[ -b "$PART_DEV" ]] && break
  sleep 0.5
done
[[ -b "$PART_DEV" ]] || die "partition device did not appear: $PART_DEV"
P_ARGS=(--target "$PART_DEV" --label "$LABEL" --yes-destroy-target)
[[ -n "$KEY_FILE" ]] && P_ARGS+=(--key-file "$KEY_FILE")
bash "$ROOT/scripts/build/make-persistence.sh" "${P_ARGS[@]}"
log "partitioned persistence ready: $PART_DEV"
