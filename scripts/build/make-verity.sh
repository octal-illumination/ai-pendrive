#!/bin/bash
# Note: This code is purely AI-generated.
# Generate and verify a dm-verity hash tree for the live rootfs squashfs.
# Uses live-boot's native support for filesystem.squashfs.{verity,roothash,p7s}.

set -euo pipefail
# shellcheck source=common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

SIGN_CERT=""
SIGN_KEY=""
PASS_FILE=""
ROOTFS=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --sign)
      SIGN_CERT="${2:?}"; SIGN_KEY="${3:?}"; shift 3 ;;
    --passphrase-file)
      PASS_FILE="${2:?}"; shift 2 ;;
    -*) die "unknown option: $1" ;;
    *)
      [[ -z "$ROOTFS" ]] || die "only one rootfs image is allowed"
      ROOTFS="$1"; shift ;;
  esac
done
[[ -n "$ROOTFS" ]] || die "usage: make-verity.sh <rootfs.squashfs> [--sign CERT KEY [--passphrase-file FILE]]"
require_file "$ROOTFS"
require_cmd veritysetup sha256sum python3
if [[ -n "$SIGN_CERT" || -n "$SIGN_KEY" ]]; then
  [[ -n "$SIGN_CERT" && -n "$SIGN_KEY" ]] || die "--sign requires CERT and KEY"
  require_file "$SIGN_CERT"
  require_file "$SIGN_KEY"
  require_cmd openssl
  if [[ -n "$PASS_FILE" ]]; then
    require_file "$PASS_FILE"
  fi
fi

VERITY_OUT="${ROOTFS}.verity"
ROOTHASH="${ROOTFS}.roothash"
SIGNATURE="${ROOTFS}.roothash.p7s"
rm -f -- "$VERITY_OUT" "$ROOTHASH" "$SIGNATURE"

DIGEST="$(file_sha256 "$ROOTFS")"
SALT="$DIGEST"
UUID="$(python3 - "$DIGEST" <<'PY'
import sys, uuid
print(uuid.uuid5(uuid.NAMESPACE_OID, sys.argv[1]))
PY
)"

veritysetup format --batch-mode --hash=sha256 \
  --salt="$SALT" --uuid="$UUID" --root-hash-file="$ROOTHASH" \
  "$ROOTFS" "$VERITY_OUT" >/dev/null
# live-boot/mount expects a bare hex root hash without a terminating newline.
ROOT_HASH="$(tr -d '[:space:]' < "$ROOTHASH")"
[[ "$ROOT_HASH" =~ ^[0-9a-fA-F]{64,}$ ]] || die "invalid verity root hash generated"
printf '%s' "$ROOT_HASH" > "$ROOTHASH"
veritysetup verify --root-hash-file="$ROOTHASH" "$ROOTFS" "$VERITY_OUT"

if [[ -n "$SIGN_CERT" ]]; then
  SIGN_ARGS=(-sign -in "$ROOTHASH" -nocerts -inkey "$SIGN_KEY" \
    -signer "$SIGN_CERT" -noattr -binary -outform der -md sha256)
  [[ -z "$PASS_FILE" ]] || SIGN_ARGS+=(-passin "file:$PASS_FILE")
  openssl smime "${SIGN_ARGS[@]}" -out "$SIGNATURE"
  log "signed verity root hash: $SIGNATURE"
fi
log "dm-verity prepared: roothash=$ROOT_HASH"
