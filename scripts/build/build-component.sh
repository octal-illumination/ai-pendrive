#!/bin/bash
# Note: This code is purely AI-generated.
# Build and publish one component bundle as a direct or chunked release artifact.

set -euo pipefail
# shellcheck source=common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

COMPONENT="${1:?usage: build-component.sh <component> <version> [out-root]}"
VERSION="$2"
OUT_ROOT="${3:-$ROOT/out/components}"
[[ "$COMPONENT" =~ ^[a-z0-9-]+$ && "$VERSION" =~ ^[A-Za-z0-9._-]+$ ]] \
  || die "invalid component or version"

WORK_DIR="${AI_PENDRIVE_BUILD_WORK:-$ROOT/tmp}/build-$COMPONENT-$VERSION"
BUNDLE_DIR="$WORK_DIR/bundle"
OUT_DIR="$OUT_ROOT/$COMPONENT/$VERSION"
ensure_clean_dir "$WORK_DIR"
ensure_clean_dir "$OUT_DIR"
mkdir -p "$WORK_DIR"
tar_path="$WORK_DIR/component-$COMPONENT.tar.zst"

bash "$ROOT/scripts/build/build-rootfs.sh" "$COMPONENT" "$VERSION" "$WORK_DIR/lb" "$BUNDLE_DIR"
require_cmd tar zstd
tar -C "$BUNDLE_DIR" -cf - . | zstd -q -T0 -3 -o "$tar_path"
bash "$ROOT/scripts/build/split-artifact.sh" \
  "$tar_path" "$OUT_DIR" "component-$COMPONENT.tar.zst" "component" \
  "$COMPONENT" "$VERSION" "$COMPONENT"
rm -rf -- "$WORK_DIR"
log "component ready: $COMPONENT $VERSION -> $OUT_DIR"
