#!/bin/bash
# Note: This code is purely AI-generated.
# Build one profile rootfs in an isolated Debian 13 environment.

set -euo pipefail
# shellcheck source=common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

PROFILE="${1:?usage: build-rootfs.sh <profile> <version> <work-dir> <bundle-dir>}"
VERSION="$2"
WORK_DIR="$3"
BUNDLE_DIR="$4"
[[ "$PROFILE" =~ ^[a-z0-9-]+$ && "$VERSION" =~ ^[A-Za-z0-9._-]+$ ]] \
  || die "invalid profile or version"
is_isolated_build_env || die "build must run inside an isolated Debian 13 VM/container"
require_cmd lb

require_file "$ROOT/config/package-lists/core.list.chroot"
require_file "$ROOT/config/apt/apt.conf"
require_file "$ROOT/build-env/SNAPSHOT"
require_file "$ROOT/profiles/shared/hardware-support.list.chroot"
[[ "$PROFILE" == "core" ]] || require_file "$ROOT/profiles/$PROFILE/packages.list.chroot"
SNAPSHOT="${AI_PENDRIVE_SNAPSHOT:-$(tr -d '[:space:]' < "$ROOT/build-env/SNAPSHOT")}"
[[ "$SNAPSHOT" =~ ^[0-9]{8}T[0-9]{6}Z$ ]] \
  || die "invalid Debian snapshot timestamp: $SNAPSHOT"
SNAPSHOT_MAIN="https://snapshot.debian.org/archive/debian/$SNAPSHOT/"
SNAPSHOT_SECURITY="https://snapshot.debian.org/archive/debian-security/$SNAPSHOT/"
ensure_clean_dir "$WORK_DIR"
ensure_clean_dir "$BUNDLE_DIR"
mkdir -p "$WORK_DIR/config" "$WORK_DIR/auto"
cp -a "$ROOT/config/." "$WORK_DIR/config/"
if [[ -f "$ROOT/config/signing/boot-signing-cert.pem" ]]; then
  mkdir -p "$WORK_DIR/config/includes.chroot/etc/ai-pendrive"
  cp -- "$ROOT/config/signing/boot-signing-cert.pem" \
    "$WORK_DIR/config/includes.chroot/etc/ai-pendrive/boot-signing-cert.pem"
  if [[ -f "$ROOT/config/signing/boot-signing-cert.der" ]]; then
    cp -- "$ROOT/config/signing/boot-signing-cert.der" \
      "$WORK_DIR/config/includes.chroot/etc/ai-pendrive/boot-signing-cert.der"
  fi
  if [[ -f "$ROOT/config/mok/ENROLL.txt" ]]; then
    cp -- "$ROOT/config/mok/ENROLL.txt" \
      "$WORK_DIR/config/includes.chroot/etc/ai-pendrive/MOK-ENROLL.txt"
  fi
fi
cp -a "$ROOT/auto/." "$WORK_DIR/auto/" 2>/dev/null || true
mkdir -p "$WORK_DIR/config/includes.chroot/usr/share/ai-pendrive/chooser" \
  "$WORK_DIR/config/includes.chroot/usr/share/backgrounds/ai-pendrive"
cp -a "$ROOT/config/chooser/." "$WORK_DIR/config/includes.chroot/usr/share/ai-pendrive/chooser/"
cp -a "$ROOT/assets/wallpapers/." "$WORK_DIR/config/includes.chroot/usr/share/backgrounds/ai-pendrive/"
: > "$WORK_DIR/config/package-lists/ai-base.list.chroot"
grep -v '^#' "$ROOT/profiles/shared/hardware-support.list.chroot" \
  >> "$WORK_DIR/config/package-lists/ai-base.list.chroot"
SELECTION_FILE="${AI_SOFTWARE_SELECTION:-$ROOT/config/software-selection.json}"
SELECTED_REPOS=""
if [[ "$PROFILE" != "core" && -f "$SELECTION_FILE" ]]; then
  require_cmd python3
  mkdir -p "$WORK_DIR/config/includes.chroot/etc/ai-pendrive"
  SELECTED_REPOS="$WORK_DIR/config/includes.chroot/etc/ai-pendrive/repos-selected.list"
  python3 "$ROOT/scripts/build/resolve-selection.py" \
    --catalog "$ROOT/config/chooser/software-catalog.json" \
    --selection "$SELECTION_FILE" \
    --output-packages "$WORK_DIR/config/package-lists/ai-profile.list.chroot" \
    --output-repos "$SELECTED_REPOS"
elif [[ "$PROFILE" != "core" ]]; then
  cp "$ROOT/profiles/$PROFILE/packages.list.chroot" \
    "$WORK_DIR/config/package-lists/ai-profile.list.chroot"
  # Legacy profile fallback: shared workstation layers.
  shared=(virtualization)
  case "$PROFILE" in
    android|dev|desktop-*) shared+=(live-build-tooling android-dev) ;;
  esac
  for layer in "${shared[@]}"; do
    fragment="$ROOT/profiles/shared/$layer.list.chroot"
    [[ -f "$fragment" ]] || die "missing shared package list: $fragment"
    grep -v '^#' "$fragment" >> "$WORK_DIR/config/package-lists/ai-base.list.chroot"
  done
fi

(
  cd "$WORK_DIR"
  lb_extra=()
  if [[ "$PROFILE" == "desktop-hyprland" ]]; then
    lb_extra+=(--backports true)
  elif [[ -n "$SELECTED_REPOS" && -r "$SELECTED_REPOS" ]] && \
      grep -qx 'debian-backports' "$SELECTED_REPOS"; then
    lb_extra+=(--backports true)
  fi
  lb config --distribution trixie --architecture amd64 \
    --binary-images iso-hybrid --mode debian --system live \
    --uefi-secure-boot enable \
    --archive-areas "main contrib non-free-firmware" \
    --mirror-bootstrap "$SNAPSHOT_MAIN" \
    --mirror-chroot "$SNAPSHOT_MAIN" \
    --mirror-chroot-security "$SNAPSHOT_SECURITY" \
    --debian-installer live --bootappend-live "boot=live components" \
    "${lb_extra[@]}"
  lb build
)
ROOTFS="$WORK_DIR/binary/live/filesystem.squashfs"
if [[ -f "$ROOTFS" ]]; then
  BINARY_DIR="${ROOTFS%/live/filesystem.squashfs}"
  cp -- "$ROOTFS" "$BUNDLE_DIR/rootfs.squashfs"
  if [[ "$PROFILE" == "core" ]]; then
    mkdir -p "$BUNDLE_DIR/boot"
    tar -C "$BINARY_DIR" --exclude='live/filesystem.squashfs' -cf - . \
      | tar -C "$BUNDLE_DIR/boot" -xf -
  fi
else
  ISO="$WORK_DIR/live-image-amd64.hybrid.iso"
  [[ -f "$ISO" ]] || { ls -la "$WORK_DIR" >&2 || true; die "missing live-build ISO and rootfs squashfs"; }
  require_cmd xorriso
  EXTRACT="$WORK_DIR/iso-extract"
  rm -rf -- "$EXTRACT"
  mkdir -p "$EXTRACT"
  xorriso -osirrox on -indev "$ISO" -extract / "$EXTRACT" >/dev/null
  [[ -f "$EXTRACT/live/filesystem.squashfs" ]] || die "ISO missing live/filesystem.squashfs"
  cp -- "$EXTRACT/live/filesystem.squashfs" "$BUNDLE_DIR/rootfs.squashfs"
  if [[ "$PROFILE" == "core" ]]; then
    mkdir -p "$BUNDLE_DIR/boot"
    cp -a "$EXTRACT/." "$BUNDLE_DIR/boot/"
    rm -f -- "$BUNDLE_DIR/boot/live/filesystem.squashfs"
  fi
  rm -rf -- "$EXTRACT"
fi
log "rootfs bundle ready for profile=$PROFILE version=$VERSION: $BUNDLE_DIR"
