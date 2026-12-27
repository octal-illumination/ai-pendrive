#!/bin/bash
# Note: This code is purely AI-generated.
# Verify and join direct or chunked artifacts back into the original file.

set -euo pipefail
# shellcheck source=common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

DIR="${1:?usage: join-artifact.sh <artifact-dir> [output-file]}"
require_dir "$DIR"
DIR="$(cd "$DIR" && pwd)"
require_file "$DIR/manifest.json"
require_file "$DIR/SHA256SUMS"
require_cmd sha256sum python3
(
  cd "$DIR"
  sha256sum -c SHA256SUMS >/dev/null
)

mapfile -t META < <(python3 - "$DIR/manifest.json" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as fh:
    m = json.load(fh)
print(m["artifact_name"])
print(m["artifact_sha256"])
for c in m["chunks"]:
    print(c["name"])
PY
)
ARTIFACT_NAME="${META[0]}"
EXPECTED_SHA="${META[1]}"
CHUNKS=("${META[@]:2}")
[[ "$ARTIFACT_NAME" =~ ^[A-Za-z0-9._-]+$ ]] || die "invalid artifact name in manifest"
DIRECT=0
if [[ ${#CHUNKS[@]} -eq 1 && "${CHUNKS[0]}" == "$ARTIFACT_NAME" && -f "$DIR/$ARTIFACT_NAME" ]]; then
  DIRECT=1
fi

OUT="${2:-$DIR/$ARTIFACT_NAME}"
mkdir -p -- "$(dirname "$OUT")"
OUT="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
if [[ "$DIRECT" -eq 1 && "$OUT" == "$DIR/$ARTIFACT_NAME" ]]; then
  ACTUAL_SHA="$(file_sha256 "$OUT")"
  [[ "$ACTUAL_SHA" == "$EXPECTED_SHA" ]] || die "artifact hash mismatch"
  log "verified direct artifact: $OUT"
  exit 0
fi
[[ ! -e "$OUT" ]] || die "refusing to overwrite: $OUT"
(
  cd "$DIR"
  for chunk in "${CHUNKS[@]}"; do
    [[ "$chunk" =~ ^[A-Za-z0-9._-]+$ ]] || die "invalid chunk name: $chunk"
    cat -- "$chunk"
  done
) > "$OUT"
ACTUAL_SHA="$(file_sha256 "$OUT")"
[[ "$ACTUAL_SHA" == "$EXPECTED_SHA" ]] || { rm -f -- "$OUT"; die "joined artifact hash mismatch"; }
log "verified joined artifact: $OUT"
