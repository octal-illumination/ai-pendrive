#!/bin/bash
# Note: This code is purely AI-generated.
# Verify release signature/checksums, optionally with metadata-only streaming mode.

set -euo pipefail
# shellcheck source=build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/build/common.sh"

DIR=""
ISO=""
PUBKEY="$ROOT/config/signing/release-signing.pub"
META_ONLY=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dir) DIR="${2:?}"; shift 2 ;;
    --iso) ISO="${2:?}"; shift 2 ;;
    --pubkey) PUBKEY="${2:?}"; shift 2 ;;
    --meta-only) META_ONLY=1; shift ;;
    *) die "unknown argument: $1" ;;
  esac
done
[[ -n "$DIR" ]] || die "usage: verify-release.sh --dir <release-dir> [--iso FILE] [--meta-only]"
require_cmd openssl sha256sum python3
require_file "$PUBKEY"
require_file "$DIR/SHA256SUMS"
require_file "$DIR/SHA256SUMS.sig"
require_file "$DIR/manifest.json"

openssl pkeyutl -verify -pubin -inkey "$PUBKEY" -rawin \
  -in "$DIR/SHA256SUMS" -sigfile "$DIR/SHA256SUMS.sig" >/dev/null \
  || die "signature verification failed"

if [[ "$META_ONLY" -eq 1 ]]; then
  EXPECTED="$(python3 - "$DIR/SHA256SUMS" <<'PY'
import sys
for line in open(sys.argv[1], encoding="utf-8"):
    h, name = line.strip().split("  ", 1)
    if name == "manifest.json":
        print(h); break
else:
    raise SystemExit("manifest.json missing from SHA256SUMS")
PY
)"
  ACTUAL="$(file_sha256 "$DIR/manifest.json")"
  [[ "$EXPECTED" == "$ACTUAL" ]] || die "manifest hash mismatch"
else
  (
    cd "$DIR"
    sha256sum -c SHA256SUMS >/dev/null
  )
fi
log "release metadata signature verified for $DIR"

if [[ -n "$ISO" ]]; then
  require_file "$ISO"
  read -r EXPECTED EXPECTED_SIZE < <(python3 - "$DIR/manifest.json" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as fh:
    m = json.load(fh)
print(m["artifact_sha256"], m["artifact_size"])
PY
)
  ACTUAL="$(sha256sum "$ISO" | awk '{print $1}')"
  [[ "$EXPECTED" == "$ACTUAL" ]] || die "reassembled artifact hash mismatch"
  [[ "$(stat -c%s "$ISO")" == "$EXPECTED_SIZE" ]] || die "reassembled artifact size mismatch"
  log "reassembled artifact hash/size match signed manifest: $ISO"
fi
