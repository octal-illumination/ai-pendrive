#!/bin/bash
# Note: This code is purely AI-generated.
# Format an explicit target as LUKS2 authenticated integrity + Btrfs persistence.
# Target must be a partition device or a preallocated image file; never auto-guesses.

set -euo pipefail
# shellcheck source=common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

TARGET=""
SIZE=""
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
    -*) die "unknown option: $1" ;;
    *) die "unexpected argument: $1" ;;
  esac
done
[[ -n "$TARGET" && "$CONFIRM" -eq 1 ]] \
  || die "usage: make-persistence.sh --target <partition-or-file> --yes-destroy-target [--size SIZE] [--key-file FILE] [--label LABEL]"
[[ "$LABEL" =~ ^[A-Za-z0-9_-]+$ ]] || die "invalid label: $LABEL"
if [[ -n "$KEY_FILE" ]]; then
  require_file "$KEY_FILE"
fi
require_cmd cryptsetup mkfs.btrfs btrfs mount umount mktemp findmnt date
[[ "$(id -u)" -eq 0 ]] || die "persistence formatting requires root (run inside isolated build env or via sudo)"

if [[ -b "$TARGET" ]]; then
  [[ "$TARGET" =~ ^/dev/(sd[a-z][0-9]+|vd[a-z][0-9]+|xvd[a-z][0-9]+|nvme[0-9]+n[0-9]+p[0-9]+|mmcblk[0-9]+p[0-9]+|loop[0-9]+p[0-9]+)$ ]] \
    || die "refusing non-partition or ambiguous block device: $TARGET"
  [[ "$(lsblk -no TYPE "$TARGET")" == "part" ]] \
    || die "refusing block device that is not a partition: $TARGET"
  [[ -z "$(findmnt -nr -o TARGET --source "$TARGET" || true)" ]] \
    || die "refusing mounted target: $TARGET"
  TARGET_BYTES="$(lsblk -bno SIZE "$TARGET" | head -1 | tr -d '[:space:]')"
elif [[ -f "$TARGET" || -n "$SIZE" ]]; then
  if [[ -n "$SIZE" ]]; then
    [[ "$SIZE" =~ ^[0-9]+[KMG]?$ ]] || die "invalid --size: $SIZE"
    truncate -s "$SIZE" "$TARGET"
  fi
  TARGET_BYTES="$(stat -c%s "$TARGET")"
else
  die "target does not exist; for an image file pass --size (e.g. 8G): $TARGET"
fi
[[ "$TARGET_BYTES" =~ ^[0-9]+$ ]] && (( TARGET_BYTES >= 268435456 )) \
  || die "persistence target is smaller than 256 MiB"

MAPPER="ai-persist-$$"
MNT=""
KEY_ARGS=()
if [[ -n "$KEY_FILE" ]]; then
  KEY_ARGS=(--key-file "$KEY_FILE")
  FORMAT_ARGS=(--batch-mode "${KEY_ARGS[@]}")
  OPEN_ARGS=("${KEY_ARGS[@]}")
else
  FORMAT_ARGS=()
  OPEN_ARGS=()
fi
cleanup() {
  set +e
  if [[ -n "$MNT" && -d "$MNT" ]]; then
    umount "$MNT" 2>/dev/null
    rmdir "$MNT" 2>/dev/null
  fi
  cryptsetup close "$MAPPER" 2>/dev/null
}
trap cleanup EXIT

log "formatting LUKS2 authenticated integrity + Btrfs persistence: $TARGET"
cryptsetup luksFormat --type luks2 --cipher aes-xts-plain64 --key-size 512 \
  --hash sha256 --pbkdf argon2id --integrity hmac-sha256 --sector-size 4096 \
  "${FORMAT_ARGS[@]}" "$TARGET"
cryptsetup open --type luks2 "${OPEN_ARGS[@]}" "$TARGET" "$MAPPER"
mkfs.btrfs -f -L "$LABEL" "/dev/mapper/$MAPPER"
MNT="$(mktemp -d "${TMPDIR:-/tmp}/ai-persist-mnt.XXXXXX")"
mount -o compress=zstd,noatime "/dev/mapper/$MAPPER" "$MNT"
for subvol in @ @home @state @snapshots; do
  btrfs subvolume create "$MNT/$subvol"
done
mkdir -p "$MNT/@state/etc/ai-pendrive"
cat > "$MNT/@state/etc/ai-pendrive/persistence.json" <<EOF
{
  "note": "All documentation and code in this project are purely AI-generated.",
  "schema": 1,
  "label": "$LABEL",
  "subvolumes": ["@", "@home", "@state", "@snapshots"],
  "created_utc": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF
sync
log "persistence ready: LUKS2 integrity=hmac-sha256 Btrfs subvolumes=@,@home,@state,@snapshots"
