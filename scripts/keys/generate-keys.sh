#!/bin/bash
# Note: This code is purely AI-generated.
# Generate local-only boot (MOK) and release signing keys plus public metadata.

set -euo pipefail
# shellcheck source=../build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/../build/common.sh"

FORCE=0
[[ "${1:-}" == "--force" ]] && FORCE=1
[[ $# -le 1 ]] || die "usage: generate-keys.sh [--force]"

require_cmd openssl python3
umask 077

SIGN_DIR="$ROOT/config/signing"
SECRET_DIR="$ROOT/secrets/signing"
CRED_DIR="$ROOT/secrets/credentials"
mkdir -p "$SIGN_DIR" "$SECRET_DIR" "$CRED_DIR"

MOK_KEY="$SECRET_DIR/boot-signing.key"
MOK_PASS="$CRED_DIR/mok.pass"
REL_KEY="$SECRET_DIR/release-signing.key"
REL_PASS="$CRED_DIR/release.pass"

if [[ -e "$MOK_KEY" || -e "$REL_KEY" ]] && [[ "$FORCE" -ne 1 ]]; then
  die "signing keys already exist; pass --force only after explicit approval"
fi
if [[ "$FORCE" -eq 1 ]]; then
  rm -f -- "$MOK_KEY" "$REL_KEY"
fi

generate_pass() {
  local out="$1"
  if [[ ! -s "$out" ]]; then
    openssl rand -hex 48 > "$out"
    chmod 600 "$out"
  fi
}
generate_pass "$MOK_PASS"
generate_pass "$REL_PASS"

log "generating RSA-4096 Secure Boot MOK key and certificate"
openssl genrsa -aes-256-cbc -passout "file:$MOK_PASS" -out "$MOK_KEY" 4096 >/dev/null 2>&1
chmod 600 "$MOK_KEY"
openssl req -new -x509 -sha256 -days 3650 \
  -key "$MOK_KEY" -passin "file:$MOK_PASS" \
  -subj "/CN=AI Pendrive Secure Boot Signing/" \
  -addext "basicConstraints=critical,CA:FALSE" \
  -addext "keyUsage=critical,digitalSignature" \
  -addext "extendedKeyUsage=codeSigning" \
  -out "$SIGN_DIR/boot-signing-cert.pem"
openssl x509 -in "$SIGN_DIR/boot-signing-cert.pem" -outform DER \
  -out "$SIGN_DIR/boot-signing-cert.der"
chmod 644 "$SIGN_DIR/boot-signing-cert.pem" "$SIGN_DIR/boot-signing-cert.der"

log "generating Ed25519 release signing key"
mkdir -p "$ROOT/tmp"
RAW_KEY="$(mktemp "$ROOT/tmp/.release-key.XXXXXX")"
trap 'rm -f -- "$RAW_KEY"' EXIT
openssl genpkey -algorithm ED25519 -out "$RAW_KEY" >/dev/null 2>&1
openssl pkey -in "$RAW_KEY" -aes-256-cbc -passout "file:$REL_PASS" -out "$REL_KEY"
rm -f -- "$RAW_KEY"
trap - EXIT
chmod 600 "$REL_KEY"
openssl pkey -in "$REL_KEY" -passin "file:$REL_PASS" -pubout \
  -out "$SIGN_DIR/release-signing.pub"
chmod 644 "$SIGN_DIR/release-signing.pub"

MOK_FP="$(openssl x509 -in "$SIGN_DIR/boot-signing-cert.pem" -noout -fingerprint -sha256 | cut -d= -f2-)"
REL_FP="$(openssl pkey -pubin -in "$SIGN_DIR/release-signing.pub" -outform DER 2>/dev/null | sha256sum | awk '{print $1}')"
python3 - "$SIGN_DIR/signing-manifest.json" "$MOK_FP" "$REL_FP" <<'PY'
import json, sys, datetime
path, mok_fp, rel_fp = sys.argv[1:]
data = {
    "note": "All documentation and code in this project are purely AI-generated.",
    "schema": 1,
    "created_utc": datetime.datetime.now(datetime.timezone.utc).replace(microsecond=0).isoformat(),
    "boot_signing": {
        "type": "X.509 self-signed MOK code-signing certificate",
        "key_algorithm": "RSA-4096",
        "certificate_sha256": mok_fp,
        "files": ["boot-signing-cert.pem", "boot-signing-cert.der"],
    },
    "release_signing": {
        "type": "OpenSSL Ed25519 detached signature key",
        "public_key_sha256": rel_fp,
        "files": ["release-signing.pub"],
    },
}
with open(path, "w", encoding="utf-8") as fh:
    json.dump(data, fh, indent=2, sort_keys=True)
    fh.write("\n")
PY
chmod 644 "$SIGN_DIR/signing-manifest.json"

log "public signing material written to config/signing/"
printf 'MOK certificate SHA-256: %s\nRelease public-key SHA-256: %s\n' "$MOK_FP" "$REL_FP"
