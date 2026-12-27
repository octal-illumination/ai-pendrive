#!/bin/bash
# Note: This code is purely AI-generated.
# Publish an artifact directly when it fits under the release-asset limit, otherwise split it into chunks.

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
require_cmd sha256sum python3
mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"
INPUT="$(cd "$(dirname "$INPUT")" && pwd)/$(basename "$INPUT")"
[[ "$ARTIFACT_NAME" =~ ^[A-Za-z0-9._-]+$ ]] || die "invalid artifact name"

LIMIT_MIB="$(split_limit_mib)"
LIMIT_BYTES=$(( LIMIT_MIB * 1024 * 1024 ))
INPUT_SIZE="$(wc -c < "$INPUT")"
DELIVERY="chunked"
if (( INPUT_SIZE <= LIMIT_BYTES )); then
  DELIVERY="direct"
fi
DIRECT_PATH="$OUT_DIR/$ARTIFACT_NAME"

rm -f -- "$OUT_DIR/$ARTIFACT_NAME".part.* "$OUT_DIR/manifest.json" "$OUT_DIR/SHA256SUMS" "$OUT_DIR/SHA256SUMS.sig"
if [[ "$INPUT" != "$DIRECT_PATH" ]]; then
  rm -f -- "$DIRECT_PATH"
fi

if [[ "$DELIVERY" == "direct" ]]; then
  if [[ "$INPUT" != "$DIRECT_PATH" ]]; then
    require_cmd cp
    cp -p --reflink=auto -- "$INPUT" "$DIRECT_PATH"
  fi
else
  require_cmd split
  split --numeric-suffixes=0 --suffix-length=3 -b "${LIMIT_MIB}M" \
    "$INPUT" "$OUT_DIR/$ARTIFACT_NAME.part."
fi

python3 - "$INPUT" "$OUT_DIR" "$ARTIFACT_NAME" "$ROLE" "$NAME" "$VERSION" "$PROFILE" "$DELIVERY" "$LIMIT_MIB" <<'PY'
import datetime, hashlib, json, os, pathlib, sys

inp, out_dir, artifact_name, role, name, version, profile, delivery, limit_mib = sys.argv[1:]
inp_path = pathlib.Path(inp)
out_path = pathlib.Path(out_dir)
limit_mib = int(limit_mib)

def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for block in iter(lambda: fh.read(4 * 1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()

if delivery == "direct":
    chunks = [out_path / artifact_name]
    artifact_size = inp_path.stat().st_size
    if chunks[0].stat().st_size != artifact_size:
        raise SystemExit("direct artifact copy size mismatch")
    artifact_sha256 = sha256_file(chunks[0])
else:
    chunks = sorted(out_path.glob(artifact_name + ".part.*"))
    artifact_size = inp_path.stat().st_size
    artifact_sha256 = sha256_file(inp_path)
if not chunks:
    raise SystemExit("no release assets produced")

chunk_entries = []
for index, path in enumerate(chunks):
    if delivery == "direct" and index == 0:
        digest = artifact_sha256
    else:
        digest = sha256_file(path)
    chunk_entries.append(
        {"name": path.name, "size": path.stat().st_size, "sha256": digest}
    )

manifest = {
    "note": "All documentation and code in this project are purely AI-generated.",
    "schema": 1,
    "role": role,
    "name": name,
    "version": version,
    "profile": profile,
    "delivery": delivery,
    "artifact_name": artifact_name,
    "artifact_size": artifact_size,
    "artifact_sha256": artifact_sha256,
    "chunk_count": len(chunks),
    "chunk_size_mib": limit_mib,
    "created_utc": datetime.datetime.now(datetime.timezone.utc)
        .replace(microsecond=0).isoformat(),
    "chunks": chunk_entries,
}
manifest_path = out_path / "manifest.json"
manifest_path.write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8")

lines = [f"{sha256_file(p)}  {p.name}" for p in [manifest_path, *chunks]]
(out_path / "SHA256SUMS").write_text("\n".join(lines) + "\n", encoding="utf-8")
PY

if [[ "$DELIVERY" == "direct" ]]; then
  log "published direct artifact $ARTIFACT_NAME in $OUT_DIR"
else
  log "split $ARTIFACT_NAME into $(find "$OUT_DIR" -maxdepth 1 -name "$ARTIFACT_NAME.part.*" | wc -l) chunk(s) in $OUT_DIR"
fi
