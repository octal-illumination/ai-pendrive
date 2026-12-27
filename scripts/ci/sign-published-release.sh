#!/bin/bash
# Note: This code is purely AI-generated.
# Sign a published GitHub release's SHA256SUMS without downloading image assets.

set -euo pipefail
# shellcheck source=../build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/../build/common.sh"

TAG="${1:?usage: sign-published-release.sh <tag> [--publish]}"
PUBLISH=0
[[ "${2:-}" == "--publish" ]] && PUBLISH=1
require_cmd gh
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
gh release download "$TAG" --pattern SHA256SUMS --pattern manifest.json --dir "$TMP"
bash "$ROOT/scripts/sign-release.sh" --dir "$TMP"
gh release upload "$TAG" "$TMP/SHA256SUMS.sig" --clobber
if [[ "$PUBLISH" -eq 1 ]]; then
  gh release edit "$TAG" --draft=false
  log "signed and published release $TAG"
else
  log "signed draft release $TAG (pass --publish to make it public)"
fi
