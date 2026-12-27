#!/bin/bash
# Note: This code is purely AI-generated.
# Restore the newest signing backup from gdrive-crypt into the local project.

set -euo pipefail
# shellcheck source=../build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/../build/common.sh"

REMOTE="${AI_PENDRIVE_GDRIVE:-gdrive-crypt:ai-pendrive}"
FORCE=0
[[ "${1:-}" == "--force" ]] && FORCE=1
[[ $# -le 1 ]] || die "usage: restore-credentials.sh [--force]"
require_cmd rclone tar zstd sha256sum

if [[ -e "$ROOT/secrets/signing/boot-signing.key" || -e "$ROOT/secrets/signing/release-signing.key" ]]; then
  [[ "$FORCE" -eq 1 ]] || die "local signing keys exist; pass --force to restore over them"
fi

ARCHIVE="$(rclone lsf --files-only "$REMOTE/credentials" | grep -E '^signing-backup-.*\.tar\.zst$' | sort | tail -1 || true)"
[[ -n "$ARCHIVE" ]] || die "no signing backup found under $REMOTE/credentials"

TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
umask 077
rclone copyto "$REMOTE/credentials/$ARCHIVE" "$TMP/$ARCHIVE"
rclone copyto "$REMOTE/credentials/$ARCHIVE.sha256" "$TMP/$ARCHIVE.sha256"
(
  cd "$TMP"
  sha256sum -c "$ARCHIVE.sha256"
)
tar -C "$ROOT" -xf "$TMP/$ARCHIVE"
mkdir -p "$ROOT/config/signing"
rclone copyto "$REMOTE/manifests/signing-manifest.json" \
  "$ROOT/config/signing/signing-manifest.json"
log "restored signing material from $REMOTE/credentials/$ARCHIVE"
