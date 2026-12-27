#!/bin/bash
# Note: This code is purely AI-generated.
# Assemble a hybrid UEFI ISO from a core boot bundle and a profile rootfs.

set -euo pipefail
# shellcheck source=common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

VERSION=""
PROFILE=""
CORE_DIR=""
PROFILE_DIR=""
OUT_DIR=""
WORK_DIR=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) VERSION="${2:?}"; shift 2 ;;
    --profile) PROFILE="${2:?}"; shift 2 ;;
    --core-dir) CORE_DIR="${2:?}"; shift 2 ;;
    --profile-dir) PROFILE_DIR="${2:?}"; shift 2 ;;
    --out-dir) OUT_DIR="${2:?}"; shift 2 ;;
    --work-dir) WORK_DIR="${2:?}"; shift 2 ;;
    *) die "unknown argument: $1" ;;
  esac
done
[[ -n "$VERSION" && -n "$PROFILE" && -n "$CORE_DIR" && -n "$PROFILE_DIR" && -n "$OUT_DIR" ]] \
  || die "required: --version --profile --core-dir --profile-dir --out-dir"
require_cmd xorriso tar
require_dir "$CORE_DIR/boot"
require_file "$PROFILE_DIR/rootfs.squashfs"
[[ -n "$WORK_DIR" ]] || WORK_DIR="$OUT_DIR/.assemble-work"
ensure_clean_dir "$WORK_DIR"
STAGE="$WORK_DIR/iso"
mkdir -p "$STAGE/live"
cp -a -- "$CORE_DIR/boot/." "$STAGE/"
cp -- "$PROFILE_DIR/rootfs.squashfs" "$STAGE/live/filesystem.squashfs"

ISO_NAME="ai-pendrive-${VERSION}-${PROFILE}-amd64.iso"
VOLID="$(printf 'AI_PEND_%s' "${VERSION//[^A-Za-z0-9]/_}" | tr '[:lower:]' '[:upper:]' | cut -c1-16)"
mkdir -p "$OUT_DIR"
ISO_PATH="$OUT_DIR/$ISO_NAME"
[[ ! -e "$ISO_PATH" ]] || die "refusing to overwrite existing ISO: $ISO_PATH"
EFI_IMG="$(find "$STAGE" -path '*/boot/grub/efi.img' -type f | head -1 || true)"
if [[ -n "$EFI_IMG" ]]; then
  EFI_REL="${EFI_IMG#"$STAGE"/}"
  XORRISO_BOOT=(-e "$EFI_REL" -no-emul-boot -isohybrid-gpt-basdat)
else
  XORRISO_BOOT=()
fi
xorriso -as mkisofs -iso-level 3 -full-iso9660-filenames -R -J \
  -V "$VOLID" "${XORRISO_BOOT[@]}" \
  -o "$ISO_PATH" "$STAGE"
rm -rf -- "$WORK_DIR"
log "assembled ISO: $ISO_PATH"
