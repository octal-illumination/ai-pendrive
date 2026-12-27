#!/bin/bash
# Note: This code is purely AI-generated.
# Mirror a signed release directory to the already-encrypted gdrive-crypt remote.

set -euo pipefail
# shellcheck source=../build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/../build/common.sh"

VERSION="${1:?usage: sync-gdrive-release.sh <version> <profile> <release-dir> [remote-base]}"
PROFILE="${2:?usage: sync-gdrive-release.sh <version> <profile> <release-dir> [remote-base]}"
DIR="${3:?usage: sync-gdrive-release.sh <version> <profile> <release-dir> [remote-base]}"
REMOTE_BASE="${4:-${AI_PENDRIVE_GDRIVE:-gdrive-crypt:ai-pendrive}}"
require_dir "$DIR"
require_cmd rclone python3
for f in manifest.json SHA256SUMS SHA256SUMS.sig; do
  require_file "$DIR/$f"
done
bash "$ROOT/scripts/verify-release.sh" --dir "$DIR"
mapfile -t ASSETS < <(bash "$ROOT/scripts/ci/release-asset-paths.sh" "$DIR")
[[ ${#ASSETS[@]} -gt 0 ]] || die "manifest lists no release assets"
RCLONE_INCLUDES=(--include 'manifest.json' --include 'SHA256SUMS' --include 'SHA256SUMS.sig')
for asset in "${ASSETS[@]}"; do
  RCLONE_INCLUDES+=(--include "$(basename "$asset")")
done
DEST="$REMOTE_BASE/images/$VERSION/$PROFILE"
rclone mkdir "$DEST"
rclone copy "$DIR" "$DEST" "${RCLONE_INCLUDES[@]}"
rclone copyto "$DIR/manifest.json" "$REMOTE_BASE/manifests/${VERSION}-${PROFILE}-manifest.json"
log "mirrored signed release $VERSION/$PROFILE to $DEST"
