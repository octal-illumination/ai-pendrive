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
cp -a "$ROOT/auto/." "$WORK_DIR/auto/" 2>/dev/null || true
mkdir -p "$WORK_DIR/config/includes.chroot/usr/share/ai-pendrive/chooser" \
  "$WORK_DIR/config/includes.chroot/usr/share/backgrounds/ai-pendrive"
cp -a "$ROOT/config/chooser/." "$WORK_DIR/config/includes.chroot/usr/share/ai-pendrive/chooser/"
cp -a "$ROOT/assets/wallpapers/." "$WORK_DIR/config/includes.chroot/usr/share/backgrounds/ai-pendrive/"
if [[ "$PROFILE" != "core" ]]; then
  cp "$ROOT/profiles/$PROFILE/packages.list.chroot" \
    "$WORK_DIR/config/package-lists/ai-profile.list.chroot"
  # Shared workstation layers: virtualisation/live-testing everywhere, plus
  # build tooling and Android SDK on the profiles that need them.
  shared=(virtualization)
  case "$PROFILE" in
    android|dev|desktop-*) shared+=(live-build-tooling android-dev) ;;
  esac
  : > "$WORK_DIR/config/package-lists/ai-base.list.chroot"
  for layer in "${shared[@]}"; do
    fragment="$ROOT/profiles/shared/$layer.list.chroot"
    [[ -f "$fragment" ]] || die "missing shared package list: $fragment"
    grep -v '^#' "$fragment" >> "$WORK_DIR/config/package-lists/ai-base.list.chroot"
  done
fi

(
  lb_extra=()
  if [[ "$PROFILE" == "desktop-hyprland" ]]; then
    lb_extra+=(--backports true)
  fi
  lb config --distribution trixie --architecture amd64 \
    --binary-images iso-hybrid --mode debian --system live \
    --uefi-secure-boot enable \
    --archive-areas "main contrib non-free-firmware" \
    --mirror-bootstrap "$SNAPSHOT_MAIN" \
    --mirror-chroot "$SNAPSHOT_MAIN" \
    --mirror-chroot-security "$SNAPSHOT_SECURITY" \
    --debian-installer none --bootappend-live "boot=live components" \
    "${lb_extra[@]}"
  lb build
)
ROOTFS="$WORK_DIR/binary/live/filesystem.squashfs"
require_file "$ROOTFS"
cp -- "$ROOTFS" "$BUNDLE_DIR/rootfs.squashfs"

if [[ "$PROFILE" == "core" ]]; then
  mkdir -p "$BUNDLE_DIR/boot"
  tar -C "$WORK_DIR/binary" --exclude='live/filesystem.squashfs' -cf - . \
    | tar -C "$BUNDLE_DIR/boot" -xf -
fi
log "rootfs bundle ready for profile=$PROFILE version=$VERSION: $BUNDLE_DIR"
