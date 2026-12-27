#!/bin/bash
# Note: This code is purely AI-generated.
# Split one artifact into <2 GiB chunks with a manifest and SHA256SUMS.

set -euo pipefail
# shellcheck source=common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

INPUT="${1:?usage: split-artifact.sh <input> <out-dir> <artifact-name> <role> <name> <version> <profile>}"
OUT_DIR="$2"
ARTIFACT_NAME="$3"
ROLE="$4"
NAME="$5"
VERSION="$6"
PROFILE="$7"
require_file "$INPUT"
require_cmd split sha256sum python3
mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"
INPUT="$(cd "$(dirname "$INPUT")" && pwd)/$(basename "$INPUT")"
[[ "$ARTIFACT_NAME" =~ ^[A-Za-z0-9._-]+$ ]] || die "invalid artifact name"

CHUNK_SIZE="$(split_limit_bytes)"
rm -f -- "$OUT_DIR/$ARTIFACT_NAME".part.*
split --numeric-suffixes=0 --suffix-length=3 -b "$CHUNK_SIZE" \
  "$INPUT" "$OUT_DIR/$ARTIFACT_NAME.part."

python3 - "$INPUT" "$OUT_DIR" "$ARTIFACT_NAME" "$ROLE" "$NAME" "$VERSION" "$PROFILE" <<'PY'
import datetime, hashlib, json, os, pathlib, sys

inp, out_dir, artifact_name, role, name, version, profile = sys.argv[1:]
inp_path = pathlib.Path(inp)
out_path = pathlib.Path(out_dir)
chunks = sorted(p for p in out_path.iterdir() if p.name.startswith(artifact_name + ".part."))

def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for block in iter(lambda: fh.read(4 * 1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()

manifest = {
    "note": "All documentation and code in this project are purely AI-generated.",
    "schema": 1,
    "role": role,
    "name": name,
    "version": version,
    "profile": profile,
    "artifact_name": artifact_name,
    "artifact_size": inp_path.stat().st_size,
    "artifact_sha256": sha256_file(inp_path),
    "chunk_size_mib": int(os.environ.get("AI_PENDRIVE_CHUNK_MIB", "1900")),
    "created_utc": datetime.datetime.now(datetime.timezone.utc)
        .replace(microsecond=0).isoformat(),
    "chunks": [
        {"name": p.name, "size": p.stat().st_size, "sha256": sha256_file(p)}
        for p in chunks
    ],
}
manifest_path = out_path / "manifest.json"
manifest_path.write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8")

lines = [f"{sha256_file(p)}  {p.name}" for p in [manifest_path, *chunks]]
(out_path / "SHA256SUMS").write_text("\n".join(lines) + "\n", encoding="utf-8")
PY
log "split $ARTIFACT_NAME into $(find "$OUT_DIR" -maxdepth 1 -name "$ARTIFACT_NAME.part.*" | wc -l) chunk(s) in $OUT_DIR"
