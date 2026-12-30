#!/bin/bash
# Note: This code is purely AI-generated.
# Assemble a hybrid UEFI ISO from a core boot bundle and a profile rootfs.

set -euo pipefail
# shellcheck source=common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

VERSION=""
PROFILE=""
CORE_DIR=""
PROFILE_DIR=""
OUT_DIR=""
WORK_DIR=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) VERSION="${2:?}"; shift 2 ;;
    --profile) PROFILE="${2:?}"; shift 2 ;;
    --core-dir) CORE_DIR="${2:?}"; shift 2 ;;
    --profile-dir) PROFILE_DIR="${2:?}"; shift 2 ;;
    --out-dir) OUT_DIR="${2:?}"; shift 2 ;;
    --work-dir) WORK_DIR="${2:?}"; shift 2 ;;
    *) die "unknown argument: $1" ;;
  esac
done
[[ -n "$VERSION" && -n "$PROFILE" && -n "$CORE_DIR" && -n "$PROFILE_DIR" && -n "$OUT_DIR" ]] \
  || die "required: --version --profile --core-dir --profile-dir --out-dir"
require_cmd xorriso tar python3
require_dir "$CORE_DIR/boot"
require_file "$PROFILE_DIR/rootfs.squashfs"
[[ -n "$WORK_DIR" ]] || WORK_DIR="$OUT_DIR/.assemble-work"
ensure_clean_dir "$WORK_DIR"
STAGE="$WORK_DIR/iso"
mkdir -p "$STAGE/live"
cp -a -- "$CORE_DIR/boot/." "$STAGE/"
cp -- "$PROFILE_DIR/rootfs.squashfs" "$STAGE/live/filesystem.squashfs"

SHIM="$(find "$STAGE" -type f -iname 'bootx64.efi' | head -1 || true)"
GRUB_EFI="$(find "$STAGE" -type f \( -iname 'grubx64.efi' -o -iname 'gcdx64.efi' \) | head -1 || true)"
[[ -n "$SHIM" && -n "$GRUB_EFI" ]] \
  || die "UEFI chain missing shim/GRUB (EFI/boot/bootx64.efi and grubx64.efi)"

SIGN_CERT="$ROOT/config/signing/boot-signing-cert.pem"
SIGN_DER="$ROOT/config/signing/boot-signing-cert.der"
SIGN_KEY="$ROOT/secrets/signing/boot-signing.key"
MOK_PASS="$ROOT/secrets/credentials/mok.pass"
SIGNING_READY=0
if [[ -f "$SIGN_CERT" && -f "$SIGN_KEY" ]]; then
  SIGNING_READY=1
fi

ARGS=("$STAGE/live/filesystem.squashfs")
if [[ "$SIGNING_READY" -eq 1 ]]; then
  ARGS+=(--sign "$SIGN_CERT" "$SIGN_KEY")
  [[ -f "$MOK_PASS" ]] && ARGS+=(--passphrase-file "$MOK_PASS")
fi
bash "$ROOT/scripts/build/make-verity.sh" "${ARGS[@]}"
ROOT_HASH="$(tr -d '[:space:]' < "$STAGE/live/filesystem.squashfs.roothash")"

INJECT_ARGS=("$STAGE" --root-hash "$ROOT_HASH")
if [[ "$SIGNING_READY" -eq 1 ]]; then
  INJECT_ARGS+=(--enforce-verity --key "$SIGN_KEY")
  [[ -f "$MOK_PASS" ]] && INJECT_ARGS+=(--passphrase-file "$MOK_PASS")
fi
python3 "$ROOT/scripts/build/inject-boot-menu.py" "${INJECT_ARGS[@]}"

if [[ -f "$SIGN_CERT" || -f "$SIGN_DER" ]]; then
  mkdir -p "$STAGE/live/mok"
  [[ -f "$SIGN_CERT" ]] && cp -- "$SIGN_CERT" "$STAGE/live/mok/boot-signing-cert.pem"
  [[ -f "$SIGN_DER" ]] && cp -- "$SIGN_DER" "$STAGE/live/mok/boot-signing-cert.der"
  [[ -f "$ROOT/config/mok/ENROLL.txt" ]] && cp -- "$ROOT/config/mok/ENROLL.txt" "$STAGE/live/mok/ENROLL.txt"
fi

# Non-UKI fallback entries still verify the rootfs hash. Only signed builds
# enforce the PKCS#7 root-hash signature there; under Secure Boot the signed
# UKI entries are the usable path because /live/vmlinuz is left unsigned.
python3 - "$STAGE" "$ROOT_HASH" "$SIGNING_READY" <<'PY'
import pathlib, sys
stage = pathlib.Path(sys.argv[1])
root_hash = sys.argv[2]
signed = sys.argv[3] == "1"
root_arg = f"dm-verity-root-hash=filesystem.squashfs:{root_hash}"
sig_flag = "dm-verity-enforce-roothash-signature"
for cfg in stage.rglob("*.cfg"):
    try:
        lines = cfg.read_text(encoding="utf-8").splitlines(keepends=True)
    except (UnicodeDecodeError, OSError):
        continue
    changed = False
    out = []
    for line in lines:
        stripped = line.lstrip()
        is_linux = stripped.startswith(("linux ", "linuxefi ")) and "/live/vmlinuz" in line
        if is_linux:
            add = ""
            if root_arg not in line:
                add += " " + root_arg
            if signed and sig_flag not in line:
                add += " " + sig_flag
            if add:
                line = line.rstrip("\n") + add + "\n"
                changed = True
        out.append(line)
    if changed:
        cfg.write_text("".join(out), encoding="utf-8")
PY

if [[ "$SIGNING_READY" -eq 1 ]]; then
  SIGN_OUT="$WORK_DIR/sign-boot"
  mkdir -p "$SIGN_OUT"
  SB_ARGS=(--cert "$SIGN_CERT" --key "$SIGN_KEY" --out-dir "$SIGN_OUT")
  [[ -f "$MOK_PASS" ]] && SB_ARGS+=(--passphrase-file "$MOK_PASS")
  BOOT_FILES=()
  shopt -s nullglob
  for uki in "$STAGE"/EFI/Linux/*.efi; do
    BOOT_FILES+=("$uki")
  done
  shopt -u nullglob
  [[ ${#BOOT_FILES[@]} -gt 0 ]] || die "no UKIs available for signing"
  bash "$ROOT/scripts/build/sign-boot.sh" "${SB_ARGS[@]}" "${BOOT_FILES[@]}"
  for f in "${BOOT_FILES[@]}"; do
    cp -- "$SIGN_OUT/$(basename "$f").signed" "$f"
  done
  cp -- "$SIGN_OUT/boot-signatures.json" "$STAGE/live/boot-signatures.json"
  log "signed Secure Boot UKIs with project MOK certificate; shim/GRUB chain verified"
fi

ISO_NAME="ai-pendrive-${VERSION}-${PROFILE}-amd64.iso"
VOLID="$(printf 'AI_PEND_%s' "${VERSION//[^A-Za-z0-9]/_}" | tr '[:lower:]' '[:upper:]' | cut -c1-16)"
mkdir -p "$OUT_DIR"
ISO_PATH="$OUT_DIR/$ISO_NAME"
[[ ! -e "$ISO_PATH" ]] || die "refusing to overwrite existing ISO: $ISO_PATH"
EFI_IMG="$(find "$STAGE" -path '*/boot/grub/efi.img' -type f | head -1 || true)"
if [[ -n "$EFI_IMG" ]]; then
  EFI_REL="${EFI_IMG#"$STAGE"/}"
  XORRISO_BOOT=(-e "$EFI_REL" -no-emul-boot -isohybrid-gpt-basdat)
else
  XORRISO_BOOT=()
fi
xorriso -as mkisofs -iso-level 3 -full-iso9660-filenames -R -J \
  -V "$VOLID" "${XORRISO_BOOT[@]}" \
  -o "$ISO_PATH" "$STAGE"
rm -rf -- "$WORK_DIR"
log "assembled ISO: $ISO_PATH"
