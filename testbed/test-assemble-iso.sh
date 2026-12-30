#!/bin/bash
# Note: This code is purely AI-generated.
# Offline test for assemble-iso.sh: verity sidecars, MOK media, signed UKIs, menu entries.

set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
export TEST_LOG="$TMP/calls.log"
: > "$TEST_LOG"
BIN="$TMP/bin"
mkdir -p "$BIN"
fail() { printf 'TEST FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'TEST OK: %s\n' "$*"; }

# Build a miniature project copy so signing/verity/UKI run against temp paths.
PROJ="$TMP/proj"
mkdir -p "$PROJ/scripts/build" "$PROJ/config/signing" "$PROJ/config/mok" \
  "$PROJ/secrets/signing" "$PROJ/secrets/credentials"
cp "$ROOT/scripts/build/"{common.sh,assemble-iso.sh,make-verity.sh,sign-boot.sh,inject-boot-menu.py,boot_profiles.py,make-uki.sh} \
  "$PROJ/scripts/build/"
cp "$ROOT/config/mok/ENROLL.txt" "$PROJ/config/mok/"
printf 'dummy-cert\n' > "$PROJ/config/signing/boot-signing-cert.pem"
printf 'dummy-der\n' > "$PROJ/config/signing/boot-signing-cert.der"
printf 'dummy-key\n' > "$PROJ/secrets/signing/boot-signing.key"
printf 'dummy-pass\n' > "$PROJ/secrets/credentials/mok.pass"
printf 'MZ-stub\n' > "$TMP/linuxx64.efi.stub"
export AI_UKI_STUB="$TMP/linuxx64.efi.stub"

cat > "$BIN/ukify" <<'EOF'
#!/bin/bash
printf 'ukify %s\n' "$*" >> "$TEST_LOG"
out=""; cmdline=""
for a in "$@"; do
  case "$a" in
    --output=*) out="${a#*=}" ;;
    --cmdline=*) cmdline="${a#*=}" ;;
  esac
done
printf 'MZ-uki\n' > "$out"
printf 'UKI\t%s\t%s\n' "$(basename "$out")" "$cmdline" >> "$TEST_LOG"
EOF
cat > "$BIN/openssl" <<'EOF'
#!/bin/bash
printf 'openssl %s\n' "$*" >> "$TEST_LOG"
out=""
prev=""
for a in "$@"; do
  [[ "$prev" == "-out" ]] && out="$a"
  prev="$a"
done
if [[ "$1" == "x509" ]]; then
  echo "sha256 Fingerprint=AA:BB:CC"
elif [[ "$1" == "pkey" ]]; then
  printf 'dummy\n' > "$out"
elif [[ "$1" == "smime" ]]; then
  printf 'dummy-p7s\n' > "$out"
elif [[ "$1" == "dgst" ]]; then
  printf 'dummy-signature'
fi
EOF
cat > "$BIN/veritysetup" <<'EOF'
#!/bin/bash
printf 'veritysetup %s\n' "$*" >> "$TEST_LOG"
if [[ "$1" == "format" ]]; then
  rootfile=""
  for a in "$@"; do
    case "$a" in --root-hash-file=*) rootfile="${a#*=}" ;; esac
  done
  printf '%064d' 0 | tr '0' 'a' > "$rootfile"
  printf 'VERITY_HASH_DEVICE' > "${!#}"
fi
EOF
cat > "$BIN/sbsign" <<'EOF'
#!/bin/bash
printf 'sbsign %s\n' "$*" >> "$TEST_LOG"
out=""; src=""
while [[ $# -gt 0 ]]; do
  case "$1" in --key|--cert) shift 2 ;; --output) out="$2"; shift 2 ;; *) src="$1"; shift ;; esac
done
cp -- "$src" "$out"
EOF
cat > "$BIN/sbverify" <<'EOF'
#!/bin/bash
printf 'sbverify %s\n' "$*" >> "$TEST_LOG"
exit 0
EOF
cat > "$BIN/xorriso" <<'EOF'
#!/bin/bash
printf 'xorriso %s\n' "$*" >> "$TEST_LOG"
out=""; stage=""
prev=""
for a in "$@"; do
  [[ "$prev" == "-o" ]] && out="$a"
  prev="$a"
  stage="$a"
done
find "$stage" -type f -printf '%P\n' | sort > "$TEST_LOG.files"
cp -- "$stage/boot/grub/grub.cfg" "$TEST_LOG.cfg"
printf 'dummy-iso\n' > "$out"
EOF
chmod +x "$BIN"/*

CORE="$TMP/core"; PROFILE_DIR="$TMP/profile"
mkdir -p "$CORE/boot/live" "$CORE/boot/EFI/Linux" "$CORE/boot/EFI/boot" \
  "$CORE/boot/boot/grub" "$PROFILE_DIR"
printf 'MZ-vmlinuz' > "$CORE/boot/live/vmlinuz"
printf 'initrd-data' > "$CORE/boot/live/initrd.img"
printf 'MZ-shim' > "$CORE/boot/EFI/boot/bootx64.efi"
printf 'MZ-grub' > "$CORE/boot/EFI/boot/grubx64.efi"
printf 'dummy-efi-img' > "$CORE/boot/boot/grub/efi.img"
printf 'menuentry "AI" {\n  linux /live/vmlinuz boot=live components\n}\n' \
  > "$CORE/boot/boot/grub/grub.cfg"
printf 'squashfs-data' > "$PROFILE_DIR/rootfs.squashfs"

PATH="$BIN:$PATH" bash "$PROJ/scripts/build/assemble-iso.sh" \
  --version 0.1.0 --profile core --core-dir "$CORE" --profile-dir "$PROFILE_DIR" \
  --out-dir "$TMP/out" --work-dir "$TMP/work" >/dev/null 2>&1
[[ -f "$TMP/out/ai-pendrive-0.1.0-core-amd64.iso" ]] || fail "ISO not produced"
[[ "$(grep -c '^sbsign ' "$TEST_LOG")" -eq 8 ]] || fail "expected 8 signed UKI profiles"
grep '^sbsign ' "$TEST_LOG" | grep -q 'vmlinuz' \
  && fail "signed build must leave /live/vmlinuz unsigned so Secure Boot uses UKIs"
for f in live/filesystem.squashfs.verity live/filesystem.squashfs.roothash \
         live/filesystem.squashfs.roothash.p7s live/mok/boot-signing-cert.pem \
         live/mok/boot-signing-cert.der live/mok/ENROLL.txt live/boot-signatures.json \
         live/boot-menu.json; do
  grep -qx "$f" "$TEST_LOG.files" || fail "missing ISO artifact: $f"
done
for id in ephemeral persistent snapshot rescue wipe ipv6 mac-stable mac-permanent; do
  grep -qx "EFI/Linux/ai-pendrive-$id.efi" "$TEST_LOG.files" \
    || fail "missing UKI: $id"
  grep -q "^    chainloader /EFI/Linux/ai-pendrive-$id.efi$" "$TEST_LOG.cfg" \
    || fail "boot menu missing UKI entry: $id"
done
grep -q 'dm-verity-enforce-roothash-signature' "$TEST_LOG.cfg" \
  || fail "signed fallback entry did not enforce verity root-hash signature"
grep -q 'dm-verity-root-hash=filesystem.squashfs:aaaaaaaa' "$TEST_LOG.cfg" \
  || fail "fallback entry missing embedded verity root hash"
grep -q $'^UKI\tai-pendrive-ephemeral.efi\t.*ai.mode=ephemeral' "$TEST_LOG" \
  || fail "ephemeral UKI missing mode cmdline"
grep -q $'^UKI\tai-pendrive-ephemeral.efi\t.*dm-verity-root-hash=filesystem.squashfs:aaaaaaaa' "$TEST_LOG" \
  || fail "ephemeral UKI missing verity root hash"
grep -q $'^UKI\tai-pendrive-ephemeral.efi\t.*dm-verity-enforce-roothash-signature' "$TEST_LOG" \
  || fail "signed ephemeral UKI missing verity enforcement"
grep -q $'^UKI\tai-pendrive-ipv6.efi\t.*ai.ipv6=1 ai.sig.ipv6=' "$TEST_LOG" \
  || fail "signed IPv6 UKI missing signature token"
grep -q $'^UKI\tai-pendrive-mac-stable.efi\t.*ai.mac=stable ai.sig.mac=' "$TEST_LOG" \
  || fail "signed stable-MAC UKI missing signature token"
for mode in persistent snapshot rescue wipe; do
  grep -q $'^UKI\tai-pendrive-'"$mode"$'.efi\t.*ai.mode='"$mode" "$TEST_LOG" \
    || fail "missing mode cmdline in UKI: $mode"
done
pass "assemble-iso builds signed UKIs, verity sidecars, MOK media, and chainloader menu"

rm -f "$PROJ/secrets/signing/boot-signing.key"
: > "$TEST_LOG"
PATH="$BIN:$PATH" bash "$PROJ/scripts/build/assemble-iso.sh" \
  --version 0.1.0 --profile core --core-dir "$CORE" --profile-dir "$PROFILE_DIR" \
  --out-dir "$TMP/out2" --work-dir "$TMP/work2" >/dev/null 2>&1
grep -q '^sbsign ' "$TEST_LOG" && fail "unsigned build must not sign boot artifacts"
grep -qx 'live/filesystem.squashfs.roothash.p7s' "$TEST_LOG.files" \
  && fail "unsigned build must not create root-hash signature"
grep -qx 'live/mok/boot-signing-cert.der' "$TEST_LOG.files" \
  || fail "unsigned build must still include public MOK media"
grep -q 'ai.sig.' "$TEST_LOG" && fail "unsigned build must not include override signatures"
grep -q 'dm-verity-enforce-roothash-signature' "$TEST_LOG.cfg" \
  && fail "unsigned build must not enforce root-hash signature"
grep -q $'^UKI\tai-pendrive-ephemeral.efi\t.*dm-verity-enforce-roothash-signature' "$TEST_LOG" \
  && fail "unsigned UKI must not enforce root-hash signature"
grep -q $'^UKI\tai-pendrive-ephemeral.efi\t.*dm-verity-root-hash=filesystem.squashfs:aaaaaaaa' "$TEST_LOG" \
  || fail "unsigned UKI missing verity root hash"
grep -qx 'EFI/Linux/ai-pendrive-ephemeral.efi' "$TEST_LOG.files" \
  || fail "unsigned build must still produce bootable UKIs"
pass "assemble-iso unsigned path omits signatures/enforcement but keeps UKIs and MOK media"
printf 'All assemble-iso tests passed\n'
