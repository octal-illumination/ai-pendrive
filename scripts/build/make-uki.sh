#!/bin/bash
# Note: This code is purely AI-generated.
# Build a UEFI Unified Kernel Image (UKI) with the systemd boot stub.

set -euo pipefail
# shellcheck source=common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

LINUX=""
INITRD=""
CMDLINE=""
OUT=""
STUB="${AI_UKI_STUB:-/usr/lib/systemd/boot/efi/linuxx64.efi.stub}"
OS_RELEASE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --linux) LINUX="${2:?}"; shift 2 ;;
    --initrd) INITRD="${2:?}"; shift 2 ;;
    --cmdline) CMDLINE="${2:?}"; shift 2 ;;
    --out) OUT="${2:?}"; shift 2 ;;
    --stub) STUB="${2:?}"; shift 2 ;;
    --os-release) OS_RELEASE="${2:?}"; shift 2 ;;
    *) die "unknown option: $1" ;;
  esac
done
[[ -n "$LINUX" && -n "$INITRD" && -n "$CMDLINE" && -n "$OUT" ]] \
  || die "usage: make-uki.sh --linux FILE --initrd FILE --cmdline TEXT --out FILE [--stub FILE] [--os-release FILE]"
require_file "$LINUX"
require_file "$INITRD"
require_file "$STUB"
require_cmd ukify
if [[ -n "$OS_RELEASE" ]]; then
  require_file "$OS_RELEASE"
fi

mkdir -p "$(dirname "$OUT")"
rm -f -- "$OUT"
UKIFY_ARGS=(build "--linux=$LINUX" "--initrd=$INITRD" "--cmdline=$CMDLINE"
  "--stub=$STUB" "--output=$OUT")
if [[ -n "$OS_RELEASE" ]]; then
  UKIFY_ARGS+=("--os-release=@$OS_RELEASE")
fi
ukify "${UKIFY_ARGS[@]}" >/dev/null
require_file "$OUT"
[[ "$(head -c 2 "$OUT")" == "MZ" ]] || die "UKI output is not PE/COFF: $OUT"
log "built UKI: $OUT"
