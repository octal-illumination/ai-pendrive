#!/bin/bash
# Note: This code is purely AI-generated.
# Sign PE/COFF boot artifacts (kernel/UKI images) with the project MOK key.

set -euo pipefail
# shellcheck source=common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

CERT=""
KEY=""
PASS_FILE=""
OUT_DIR=""
FILES=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --cert) CERT="${2:?}"; shift 2 ;;
    --key) KEY="${2:?}"; shift 2 ;;
    --passphrase-file) PASS_FILE="${2:?}"; shift 2 ;;
    --out-dir) OUT_DIR="${2:?}"; shift 2 ;;
    -*) die "unknown option: $1" ;;
    *) FILES+=("$1"); shift ;;
  esac
done
[[ -n "$CERT" && -n "$KEY" && -n "$OUT_DIR" && ${#FILES[@]} -gt 0 ]] \
  || die "usage: sign-boot.sh --cert CERT --key KEY --out-dir DIR FILE..."
require_file "$CERT"
require_file "$KEY"
require_cmd sbsign sbverify sha256sum openssl python3
if [[ -n "$PASS_FILE" ]]; then
  require_file "$PASS_FILE"
fi
mkdir -p "$OUT_DIR"

WORK_KEY=""
cleanup() {
  if [[ -n "$WORK_KEY" ]]; then
    rm -f -- "$WORK_KEY"
  fi
}
trap cleanup EXIT

SIGN_KEY="$KEY"
if [[ -n "$PASS_FILE" ]]; then
  WORK_KEY="$(mktemp "${TMPDIR:-/tmp}/ai-boot-key.XXXXXX")"
  chmod 600 "$WORK_KEY"
  openssl pkey -in "$KEY" -passin "file:$PASS_FILE" -out "$WORK_KEY"
  SIGN_KEY="$WORK_KEY"
fi

MANIFEST="$OUT_DIR/boot-signatures.json"
ROWS="$(mktemp "${TMPDIR:-/tmp}/ai-boot-sign.XXXXXX")"
trap 'rm -f -- "$ROWS"; cleanup' EXIT
CERT_FP="$(openssl x509 -in "$CERT" -noout -fingerprint -sha256 | cut -d= -f2-)"

for src in "${FILES[@]}"; do
  require_file "$src"
  [[ "$(head -c2 "$src")" == "MZ" ]] || die "not a PE/COFF image: $src"
  base="$(basename "$src")"
  out="$OUT_DIR/${base}.signed"
  tmp_out="$OUT_DIR/.${base}.signed.tmp"
  rm -f -- "$tmp_out"
  sbsign --key "$SIGN_KEY" --cert "$CERT" --output "$tmp_out" "$src"
  sbverify --cert "$CERT" "$tmp_out"
  mv -f -- "$tmp_out" "$out"
  printf '%s\t%s\n' "${base}.signed" "$(file_sha256 "$out")" >> "$ROWS"
  log "signed boot artifact: $out"
done

python3 - "$MANIFEST" "$CERT_FP" "$ROWS" <<'PY'
import datetime, json, sys
path, cert_fp, rows_path = sys.argv[1:]
entries = []
with open(rows_path, encoding="utf-8") as fh:
    for line in fh:
        line = line.rstrip("\n")
        if not line:
            continue
        name, digest = line.split("\t", 1)
        entries.append({"name": name, "sha256": digest})
data = {
    "note": "All documentation and code in this project are purely AI-generated.",
    "schema": 1,
    "created_utc": datetime.datetime.now(datetime.timezone.utc).replace(microsecond=0).isoformat(),
    "certificate_sha256": cert_fp,
    "artifacts": sorted(entries, key=lambda e: e["name"]),
}
with open(path, "w", encoding="utf-8") as fh:
    json.dump(data, fh, indent=2, sort_keys=True)
    fh.write("\n")
PY
log "boot signature manifest: $MANIFEST"
