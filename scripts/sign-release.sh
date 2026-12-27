#!/bin/bash
# Note: This code is purely AI-generated.
# Sign a release directory's SHA256SUMS with the local Ed25519 release key.
# Private keys never leave the trusted local environment.

set -euo pipefail
# shellcheck source=build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/build/common.sh"

DIR=""
KEY_DIR="$ROOT/secrets/signing"
PASS_FILE="$ROOT/secrets/credentials/release.pass"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dir) DIR="${2:?}"; shift 2 ;;
    --key-dir) KEY_DIR="${2:?}"; shift 2 ;;
    --pass-file) PASS_FILE="${2:?}"; shift 2 ;;
    *) die "unknown argument: $1" ;;
  esac
done
[[ -n "$DIR" ]] || die "usage: sign-release.sh --dir <release-dir> [--key-dir DIR] [--pass-file FILE]"
require_cmd openssl python3
require_file "$DIR/SHA256SUMS"
require_file "$DIR/manifest.json"
require_file "$KEY_DIR/release-signing.key"
require_file "$PASS_FILE"
python3 - "$DIR/SHA256SUMS" "$DIR/manifest.json" <<'SIGNCHECK'
import hashlib, pathlib, sys
lines = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8").splitlines()
expected = None
for line in lines:
    if "  " not in line:
        continue
    digest, name = line.split("  ", 1)
    if name == "manifest.json":
        expected = digest
        break
if expected is None:
    raise SystemExit("manifest.json missing from SHA256SUMS")
actual = hashlib.sha256(pathlib.Path(sys.argv[2]).read_bytes()).hexdigest()
if actual != expected:
    raise SystemExit("manifest.json hash mismatch in SHA256SUMS")
SIGNCHECK
KEY_DIR="$(cd "$KEY_DIR" && pwd)"
PASS_FILE="$(cd "$(dirname "$PASS_FILE")" && pwd)/$(basename "$PASS_FILE")"

openssl pkeyutl -sign -inkey "$KEY_DIR/release-signing.key" \
  -passin "file:$PASS_FILE" -rawin -in "$DIR/SHA256SUMS" \
  -out "$DIR/SHA256SUMS.sig"
chmod 644 "$DIR/SHA256SUMS.sig"
log "signed $DIR/SHA256SUMS -> $DIR/SHA256SUMS.sig"
