#!/bin/bash
# Note: This code is purely AI-generated.
# Print the release asset paths listed in a manifest, one per line.

set -euo pipefail
# shellcheck source=../build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/../build/common.sh"

DIR="${1:?usage: release-asset-paths.sh <release-dir>}"
require_dir "$DIR"
require_file "$DIR/manifest.json"
require_cmd python3
python3 - "$DIR/manifest.json" "$DIR" <<'PY'
import json, pathlib, re, sys

manifest_path = pathlib.Path(sys.argv[1])
out_dir = pathlib.Path(sys.argv[2])
with open(manifest_path, encoding="utf-8") as fh:
    manifest = json.load(fh)
chunks = manifest.get("chunks", [])
if not chunks:
    raise SystemExit("manifest has no release assets")
for chunk in chunks:
    name = chunk["name"]
    if not re.fullmatch(r"[A-Za-z0-9._-]+", name):
        raise SystemExit(f"invalid release asset name: {name}")
    print(out_dir / name)
PY
