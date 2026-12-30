#!/bin/bash
# Note: This code is purely AI-generated.
# Offline test for assemble-iso.sh: verity sidecars, MOK media, boot signing, cfg flag.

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

# Build a miniature project copy so signing/make-verity run against temp paths.
PROJ="$TMP/proj"
mkdir -p "$PROJ/scripts/build" "$PROJ/config/signing" "$PROJ/config/mok" \
  "$PROJ/secrets/signing" "$PROJ/secrets/credentials"
cp "$ROOT/scripts/build/"{common.sh,assemble-iso.sh,make-verity.sh,sign-boot.sh,inject-boot-menu.py} \
  "$PROJ/scripts/build/"
cp "$ROOT/config/mok/ENROLL.txt" "$PROJ/config/mok/"
printf 'dummy-cert\n' > "$PROJ/config/signing/boot-signing-cert.pem"
printf 'dummy-der\n' > "$PROJ/config/signing/boot-signing-cert.der"
printf 'dummy-key\n' > "$PROJ/secrets/signing/boot-signing.key"
printf 'dummy-pass\n' > "$PROJ/secrets/credentials/mok.pass"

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
mkdir -p "$CORE/boot/live" "$CORE/boot/EFI/Linux" "$CORE/boot/boot/grub" "$PROFILE_DIR"
printf 'MZ-vmlinuz' > "$CORE/boot/live/vmlinuz"
printf 'MZ-uki' > "$CORE/boot/EFI/Linux/ai-pendrive.efi"
printf 'dummy-efi-img' > "$CORE/boot/boot/grub/efi.img"
printf 'menuentry "AI" {\n  linux /live/vmlinuz boot=live components\n}\n' \
  > "$CORE/boot/boot/grub/grub.cfg"
printf 'squashfs-data' > "$PROFILE_DIR/rootfs.squashfs"

PATH="$BIN:$PATH" bash "$PROJ/scripts/build/assemble-iso.sh" \
  --version 0.1.0 --profile core --core-dir "$CORE" --profile-dir "$PROFILE_DIR" \
  --out-dir "$TMP/out" --work-dir "$TMP/work" >/dev/null 2>&1
[[ -f "$TMP/out/ai-pendrive-0.1.0-core-amd64.iso" ]] || fail "ISO not produced"
grep -q '^sbsign ' "$TEST_LOG" || fail "boot signing not invoked"
[[ "$(grep -c '^sbsign ' "$TEST_LOG")" -eq 2 ]] || fail "expected kernel and UKI signatures"
for f in live/filesystem.squashfs.verity live/filesystem.squashfs.roothash \
         live/filesystem.squashfs.roothash.p7s live/mok/boot-signing-cert.pem \
         live/mok/boot-signing-cert.der live/mok/ENROLL.txt live/boot-signatures.json; do
  grep -qx "$f" "$TEST_LOG.files" || fail "missing ISO artifact: $f"
done
grep -q 'dm-verity-enforce-roothash-signature' "$TEST_LOG.cfg" \
  || fail "signed build did not enforce verity root-hash signature"
for mode in Ephemeral Persistent Snapshot Rescue Wipe; do
  grep -q "AI Pendrive - $mode" "$TEST_LOG.cfg" \
    || fail "boot menu missing mode: $mode"
done
grep -q 'ai.ipv6=1' "$TEST_LOG.cfg" || fail "boot menu missing IPv6 override"
grep -q 'ai.mac=stable' "$TEST_LOG.cfg" || fail "boot menu missing stable MAC override"
grep -q 'ai.sig.ipv6=' "$TEST_LOG.cfg" || fail "signed boot menu missing IPv6 signature"
grep -q 'ai.sig.mac=' "$TEST_LOG.cfg" || fail "signed boot menu missing MAC signature"
pass "assemble-iso adds verity sidecars, MOK media, signed boot artifacts, boot menu, and cfg enforcement"

rm -f "$PROJ/secrets/signing/boot-signing.key"
: > "$TEST_LOG"
PATH="$BIN:$PATH" bash "$PROJ/scripts/build/assemble-iso.sh" \
  --version 0.1.0 --profile core --core-dir "$CORE" --profile-dir "$PROFILE_DIR" \
  --out-dir "$TMP/out2" --work-dir "$TMP/work2" >/dev/null 2>&1
grep -q 'dm-verity-enforce-roothash-signature' "$TEST_LOG.cfg" \
  && fail "unsigned build must not enforce signature"
grep -qx 'live/filesystem.squashfs.roothash.p7s' "$TEST_LOG.files" \
  && fail "unsigned build must not create root-hash signature"
grep -qx 'live/mok/boot-signing-cert.der' "$TEST_LOG.files" \
  || fail "unsigned build must still include public MOK media"
grep -q 'ai.sig.' "$TEST_LOG.cfg" \
  && fail "unsigned build must not include override signatures"
pass "assemble-iso unsigned path omits signatures and enforcement but keeps MOK media"
printf 'All assemble-iso tests passed\n'
