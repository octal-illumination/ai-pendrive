#!/bin/bash
# Note: This code is purely AI-generated.
# Local orchestrator: build/assemble, publish direct or chunked release assets, and optionally sign.

set -euo pipefail
# shellcheck source=build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/build/common.sh"

VERSION=""
PROFILE="core"
OUT_DIR="$ROOT/out/release"
WORK_DIR=""
COMPONENTS_DIR="$ROOT/out/components"
ASSEMBLE_ONLY=0
SIGN=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) VERSION="${2:?}"; shift 2 ;;
    --profile) PROFILE="${2:?}"; shift 2 ;;
    --out-dir) OUT_DIR="${2:?}"; shift 2 ;;
    --work-dir) WORK_DIR="${2:?}"; shift 2 ;;
    --components-dir) COMPONENTS_DIR="${2:?}"; shift 2 ;;
    --assemble-only) ASSEMBLE_ONLY=1; shift ;;
    --sign) SIGN=1; shift ;;
    *) die "unknown argument: $1" ;;
  esac
done
[[ -n "$VERSION" ]] || die "usage: build-image.sh --version <ver> [--profile core] [--out-dir DIR] [--work-dir DIR] [--assemble-only] [--sign]"
[[ "$PROFILE" =~ ^[a-z0-9-]+$ && "$VERSION" =~ ^[A-Za-z0-9._-]+$ ]] || die "invalid profile/version"
[[ -n "$WORK_DIR" ]] || WORK_DIR="${AI_PENDRIVE_BUILD_WORK:-$ROOT/tmp}/image-$VERSION-$PROFILE"
CORE_DIR="$COMPONENTS_DIR/core/$VERSION/extracted"
PROFILE_DIR="$COMPONENTS_DIR/$PROFILE/$VERSION/extracted"

if [[ "$ASSEMBLE_ONLY" -eq 0 ]]; then
  is_isolated_build_env || die "full build requires isolated Debian 13 VM/container; use --assemble-only for prebuilt components"
  bash "$ROOT/scripts/build/build-component.sh" core "$VERSION" "$COMPONENTS_DIR"
  if [[ "$PROFILE" != "core" ]]; then
    bash "$ROOT/scripts/build/build-component.sh" "$PROFILE" "$VERSION" "$COMPONENTS_DIR"
  fi
  mkdir -p "$WORK_DIR"
  adjuncts=(core)
  [[ "$PROFILE" == "core" ]] || adjuncts+=("$PROFILE")
  for name in "${adjuncts[@]}"; do
    dir="$COMPONENTS_DIR/$name/$VERSION/extracted"
    rm -rf -- "$dir"; mkdir -p "$dir"
    tar_path="$WORK_DIR/join-${name}-${VERSION}.tar.zst"
    rm -f -- "$tar_path"
    bash "$ROOT/scripts/build/join-artifact.sh" "$COMPONENTS_DIR/$name/$VERSION" "$tar_path"
    tar -C "$dir" -xf "$tar_path"
    rm -f -- "$tar_path"
  done
fi

ACOMP_DIR="$PROFILE_DIR"
mkdir -p "$OUT_DIR"
bash "$ROOT/scripts/build/assemble-iso.sh" --version "$VERSION" --profile "$PROFILE" \
  --core-dir "$CORE_DIR" --profile-dir "$ACOMP_DIR" --out-dir "$OUT_DIR" \
  --work-dir "$WORK_DIR/assemble"
ISO_PATH="$OUT_DIR/ai-pendrive-${VERSION}-${PROFILE}-amd64.iso"
SPLIT_DIR="$OUT_DIR/chunks-${PROFILE}"
rm -rf -- "$SPLIT_DIR"
bash "$ROOT/scripts/build/split-artifact.sh" "$ISO_PATH" "$SPLIT_DIR" \
  "$(basename "$ISO_PATH")" "image" "$PROFILE" "$VERSION" "$PROFILE"
if [[ "$SIGN" -eq 1 ]]; then
  bash "$ROOT/scripts/sign-release.sh" --dir "$SPLIT_DIR"
fi
log "release directory: $SPLIT_DIR"
