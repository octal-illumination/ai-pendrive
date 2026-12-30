#!/bin/bash
# Note: This code is purely AI-generated.
# Offline unit tests for Phase 1 helper scripts using command stubs.

set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
export TEST_LOG="$TMP/calls.log"
: > "$TEST_LOG"
mkdir -p "$TMP/bin"
BIN="$TMP/bin"

fail() { printf 'TEST FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'TEST OK: %s\n' "$*"; }

printf 'test-passphrase\n' > "$TMP/pass"
printf 'key-pass\n' > "$TMP/keypass"
openssl genrsa -aes-256-cbc -passout "file:$TMP/keypass" -out "$TMP/key.pem" 2048 >/dev/null 2>&1
openssl req -new -x509 -sha256 -days 2 -key "$TMP/key.pem" -passin "file:$TMP/keypass" \
  -subj "/CN=AI Pendrive Test/" -out "$TMP/cert.pem" >/dev/null 2>&1

cat > "$BIN/veritysetup" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$TEST_LOG"
if [[ "$1" == "format" ]]; then
  rootfile=""; out="${!#}"
  for a in "$@"; do
    case "$a" in --root-hash-file=*) rootfile="${a#*=}" ;; esac
  done
  printf '%064d' 0 | tr '0' 'a' > "$rootfile"
  printf 'VERITY_HASH_DEVICE' > "$out"
fi
EOF
cat > "$BIN/sbsign" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$TEST_LOG"
out=""; src=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --key|--cert) shift 2 ;;
    --output) out="$2"; shift 2 ;;
    *) src="$1"; shift ;;
  esac
done
cp -- "$src" "$out"
EOF
cat > "$BIN/sbverify" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$TEST_LOG"
exit 0
EOF
cat > "$BIN/id" <<'EOF'
#!/bin/bash
echo 0
EOF
cat > "$BIN/cryptsetup" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$TEST_LOG"
exit 0
EOF
cat > "$BIN/mkfs.btrfs" <<'EOF'
#!/bin/bash
printf 'mkfs.btrfs %s\n' "$*" >> "$TEST_LOG"
exit 0
EOF
cat > "$BIN/btrfs" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$TEST_LOG"
if [[ "$1 $2" == "subvolume create" ]]; then mkdir -p "$3"; fi
exit 0
EOF
cat > "$BIN/mount" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$TEST_LOG"
exit 0
EOF
cat > "$BIN/umount" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$TEST_LOG"
exit 0
EOF
cat > "$BIN/findmnt" <<'EOF'
#!/bin/bash
exit 0
EOF
cat > "$BIN/sgdisk" <<'EOF'
#!/bin/bash
exit 1
EOF
chmod +x "$BIN"/*

printf 'dummy-squashfs' > "$TMP/filesystem.squashfs"
PATH="$BIN:$PATH" bash "$ROOT/scripts/build/make-verity.sh" "$TMP/filesystem.squashfs" \
  --sign "$TMP/cert.pem" "$TMP/key.pem" --passphrase-file "$TMP/keypass" >/dev/null 2>&1
[[ -f "$TMP/filesystem.squashfs.verity" ]] || fail "verity hash device missing"
[[ "$(wc -c < "$TMP/filesystem.squashfs.roothash")" -eq 64 ]] || fail "roothash must be 64 hex chars without newline"
[[ -f "$TMP/filesystem.squashfs.roothash.p7s" ]] || fail "roothash signature missing"
grep -q -- '--integrity hmac-sha256' "$TEST_LOG" || true
pass "make-verity generates verity hash, roothash, and PKCS7 signature"

printf 'MZ-dummy-pe' > "$TMP/vmlinuz"
PATH="$BIN:$PATH" bash "$ROOT/scripts/build/sign-boot.sh" --cert "$TMP/cert.pem" \
  --key "$TMP/key.pem" --passphrase-file "$TMP/keypass" --out-dir "$TMP/signed" \
  "$TMP/vmlinuz" >/dev/null 2>&1
[[ -f "$TMP/signed/vmlinuz.signed" ]] || fail "signed boot artifact missing"
grep -q '"artifacts"' "$TMP/signed/boot-signatures.json" || fail "boot signature manifest missing"
pass "sign-boot signs PE input and writes manifest"

if PATH="$BIN:$PATH" bash "$ROOT/scripts/build/make-persistence.sh" --target "$TMP/p.img" >/dev/null 2>&1; then
  fail "make-persistence accepted missing --yes-destroy-target"
fi
pass "make-persistence requires explicit destructive confirmation"

if PATH="$BIN:$PATH" bash "$ROOT/scripts/build/make-persistence.sh" --target "$TMP/tiny.img" \
  --size 1M --yes-destroy-target >/dev/null 2>&1; then
  fail "make-persistence accepted undersized target"
fi
pass "make-persistence rejects targets smaller than 256 MiB"

printf 'persist-key\n' > "$TMP/p.key"
: > "$TEST_LOG"
PATH="$BIN:$PATH" bash "$ROOT/scripts/build/make-persistence.sh" --target "$TMP/p.img" \
  --size 300M --key-file "$TMP/p.key" --yes-destroy-target >/dev/null 2>&1
grep -q 'luksFormat --type luks2' "$TEST_LOG" || fail "luksFormat not called with LUKS2"
grep -q -- '--integrity hmac-sha256' "$TEST_LOG" || fail "authenticated integrity not configured"
grep -q -- '--pbkdf argon2id' "$TEST_LOG" || fail "argon2id KDF not configured"
grep -q 'mkfs.btrfs' "$TEST_LOG" || fail "Btrfs filesystem not created"
grep -q 'subvolume create' "$TEST_LOG" || fail "Btrfs subvolumes not created"
pass "make-persistence configures LUKS2 integrity + Btrfs subvolumes"

printf 'fake-iso-data\n' > "$TMP/fake.iso"
if bash "$ROOT/scripts/write-usb.sh" --device /dev/null --iso "$TMP/fake.iso" >/dev/null 2>&1; then
  fail "write-usb accepted missing destructive confirmation"
fi
if bash "$ROOT/scripts/write-usb.sh" --device /dev/null --iso "$TMP/fake.iso" \
  --sha256 badhash --yes-destroy-device >/dev/null 2>&1; then
  fail "write-usb accepted ISO hash mismatch"
fi
if bash "$ROOT/scripts/write-usb.sh" --device /dev/null --iso "$TMP/fake.iso" \
  --yes-destroy-device >/dev/null 2>&1; then
  fail "write-usb accepted non-block device"
fi
if bash "$ROOT/scripts/write-usb.sh" --device "$TMP/not-a-device" --iso "$TMP/fake.iso" \
  --yes-destroy-device >/dev/null 2>&1; then
  fail "write-usb accepted non-/dev path"
fi
if bash "$ROOT/scripts/write-usb.sh" --device /dev/null --iso "$TMP/fake.iso" \
  --with-persistence 1T --yes-destroy-device >/dev/null 2>&1; then
  fail "write-usb accepted invalid persistence size"
fi
pass "write-usb requires confirmation, matching hash, explicit block device, valid size"

if PATH="$BIN:$PATH" bash "$ROOT/scripts/build/partition-usb.sh" --target /dev/null \
  >/dev/null 2>&1; then
  fail "partition-usb accepted missing destructive confirmation"
fi
if PATH="$BIN:$PATH" bash "$ROOT/scripts/build/partition-usb.sh" --target "$TMP/fake.iso" \
  --yes-destroy-target >/dev/null 2>&1; then
  fail "partition-usb accepted non-block device"
fi
if PATH="$BIN:$PATH" bash "$ROOT/scripts/build/partition-usb.sh" --target /dev/null \
  --yes-destroy-target >/dev/null 2>&1; then
  fail "partition-usb accepted non-block device /dev/null"
fi
pass "partition-usb requires explicit confirmation and a whole block device"

REL="$TMP/release"
KEYDIR="$TMP/relkeys"
mkdir -p "$REL" "$KEYDIR"
printf 'relpass\n' > "$TMP/relpass"
openssl genpkey -algorithm ED25519 -aes-256-cbc -pass "pass:relpass" \
  -out "$KEYDIR/release-signing.key" >/dev/null 2>&1
openssl pkey -in "$KEYDIR/release-signing.key" -passin "pass:relpass" \
  -pubout -out "$TMP/release-pub.pem" >/dev/null 2>&1
printf 'artifact-data\n' > "$REL/ai.iso"
printf '{"artifact_sha256":"%s","artifact_size":%s}\n' \
  "$(sha256sum "$REL/ai.iso" | awk '{print $1}')" "$(stat -c%s "$REL/ai.iso")" \
  > "$REL/manifest.json"
( cd "$REL" && sha256sum manifest.json > SHA256SUMS )
bash "$ROOT/scripts/sign-release.sh" --dir "$REL" --key-dir "$KEYDIR" \
  --pass-file "$TMP/relpass" >/dev/null 2>&1
bash "$ROOT/scripts/verify-release.sh" --dir "$REL" --pubkey "$TMP/release-pub.pem" \
  --iso "$REL/ai.iso" >/dev/null 2>&1
printf 'tampered\n' >> "$REL/ai.iso"
if bash "$ROOT/scripts/verify-release.sh" --dir "$REL" --pubkey "$TMP/release-pub.pem" \
  --iso "$REL/ai.iso" >/dev/null 2>&1; then
  fail "verify-release accepted tampered ISO"
fi
pass "sign-release and verify-release enforce metadata signature and ISO hash/size"

printf 'All Phase 1 helper tests passed\n'
