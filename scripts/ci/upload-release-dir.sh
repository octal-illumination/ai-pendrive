#!/bin/bash
# Note: This code is purely AI-generated.
# Publish a locally produced release directory (chunks + signature) to GitHub.

set -euo pipefail
# shellcheck source=../build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/../build/common.sh"

TAG="${1:?usage: upload-release-dir.sh <tag> <dir> [title]}"
DIR="${2:?usage: upload-release-dir.sh <tag> <dir> [title]}"
TITLE="${3:-AI Pendrive release $TAG}"
require_dir "$DIR"
require_file "$DIR/SHA256SUMS"
require_file "$DIR/SHA256SUMS.sig"
require_file "$DIR/manifest.json"
require_cmd python3

bash "$ROOT/scripts/verify-release.sh" --dir "$DIR"
bash "$ROOT/scripts/ci/github-release.sh" upload "$TAG" "$TITLE" \
  "$DIR"/manifest.json "$DIR"/SHA256SUMS "$DIR"/SHA256SUMS.sig "$DIR"/*.part.*
log "published signed release $TAG from $DIR"
