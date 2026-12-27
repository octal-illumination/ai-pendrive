#!/bin/bash
# Note: This code is purely AI-generated.
# Audit tracked content for secrets, private key material, and personal paths.

set -euo pipefail
# shellcheck source=../build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/../build/common.sh"

MODE="--tracked"
[[ "${1:-}" == "--history" ]] && MODE="--history"
[[ $# -le 1 ]] || die "usage: audit-secrets.sh [--history]"
require_cmd git grep

cd "$ROOT"
FAIL=0
SELF="scripts/keys/audit-secrets.sh"

scan_stream() {
  local label="$1"
  local content="$2"
  local pattern="$3"
  local hits
  hits="$(printf '%s' "$content" | grep -aInE -- "$pattern" | grep -v "^.*:$SELF:" || true)"
  if [[ -n "$hits" ]]; then
    printf 'FAIL [%s]: %s\n' "$label" "$pattern" >&2
    printf '%s\n' "$hits" | head -20 >&2
    FAIL=1
  fi
}

if [[ "$MODE" == "--history" ]]; then
  CONTENT="$(git log -p --all -- . ':!scripts/keys/audit-secrets.sh' 2>/dev/null || true)"
else
  CONTENT="$(git ls-files -z | xargs -0 -r grep -aInH '' -- 2>/dev/null || true)"
fi

SECRET_PATTERNS=(
  'BEGIN [A-Z ]*PRIVATE KEY'
  'gh[pousr]_[A-Za-z0-9_]{20,}'
  'sk-[A-Za-z0-9_-]{20,}'
  'AKIA[0-9A-Z]{16}'
  'AIza[0-9A-Za-z_-]{35}'
)
for pat in "${SECRET_PATTERNS[@]}"; do
  scan_stream "secret" "$CONTENT" "$pat"
done

PATH_PATTERNS=(
  '(^|[^A-Za-z0-9._-])/home/[A-Za-z0-9._-]+'
  '(^|[^A-Za-z0-9._-])/Users/[A-Za-z0-9._-]+'
  '(^|[^A-Za-z0-9._-])/run/media/[A-Za-z0-9._-]+'
  'My Passport'
)
for pat in "${PATH_PATTERNS[@]}"; do
  scan_stream "personal-path" "$CONTENT" "$pat"
done

if [[ "$MODE" != "--history" ]]; then
  BAD_FILES="$(git ls-files | grep -E '(^|/)(secrets|tmp)/|\.(key|age|p12|pfx)$|(^|/)\.env(\.|$)|\.token$|\.secret$' || true)"
  if [[ -n "$BAD_FILES" ]]; then
    printf 'FAIL: sensitive files are tracked:\n%s\n' "$BAD_FILES" >&2
    FAIL=1
  fi
  PEM_FILES="$(git ls-files '*.pem' | grep -v '^config/signing/boot-signing-cert\.pem$' || true)"
  if [[ -n "$PEM_FILES" ]]; then
    printf 'FAIL: unexpected PEM files are tracked:\n%s\n' "$PEM_FILES" >&2
    FAIL=1
  fi
fi

if [[ "$FAIL" -ne 0 ]]; then
  die "repository audit failed"
fi
log "repository audit passed ($MODE)"
