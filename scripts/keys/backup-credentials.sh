#!/bin/bash
# Note: This code is purely AI-generated.
# Back up local signing keys/passphrases to the encrypted gdrive-crypt remote.

set -euo pipefail
# shellcheck source=../build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/../build/common.sh"

REMOTE="${AI_PENDRIVE_GDRIVE:-gdrive-crypt:ai-pendrive}"
[[ $# -eq 0 ]] || die "usage: backup-credentials.sh"
require_cmd rclone tar zstd sha256sum

SIGN_DIR="$ROOT/secrets/signing"
CRED_DIR="$ROOT/secrets/credentials"
MANIFEST="$ROOT/config/signing/signing-manifest.json"
require_dir "$SIGN_DIR"
require_dir "$CRED_DIR"
require_file "$MANIFEST"

TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
umask 077
TS="$(date -u +%Y%m%dT%H%M%SZ)"
ARCHIVE="signing-backup-${TS}.tar.zst"

tar -C "$ROOT" -cf - secrets/signing secrets/credentials | zstd -q -o "$TMP/$ARCHIVE"
(
  cd "$TMP"
  sha256sum "$ARCHIVE" > "$ARCHIVE.sha256"
)

rclone mkdir "$REMOTE/credentials"
rclone mkdir "$REMOTE/manifests"
rclone copyto "$TMP/$ARCHIVE" "$REMOTE/credentials/$ARCHIVE"
rclone copyto "$TMP/$ARCHIVE.sha256" "$REMOTE/credentials/$ARCHIVE.sha256"
rclone copyto "$MANIFEST" "$REMOTE/manifests/signing-manifest.json"
log "backed up signing material to $REMOTE/credentials/$ARCHIVE"
printf 'archive=%s\nsha256_file=%s\n' "$ARCHIVE" "$ARCHIVE.sha256"
