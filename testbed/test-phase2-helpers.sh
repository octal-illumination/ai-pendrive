#!/bin/bash
# Note: This code is purely AI-generated.
# Offline Phase 2 tests: vault auto-lock, shell env, storage policy, stick helpers, Tailscale.

set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
export HOME="$TMP/home" XDG_RUNTIME_DIR="$TMP/run" AI_STATE_DIR="$TMP/state"
export AI_ETC_DIR="$TMP/etc" AI_DATA_ROOT="$TMP/AI-Data"
mkdir -p "$HOME" "$XDG_RUNTIME_DIR" "$AI_STATE_DIR" "$TMP/bin"
chmod 700 "$XDG_RUNTIME_DIR"
BIN="$ROOT/config/includes.chroot/usr/local/bin"
export AI_PENDRIVE_COMMON="$ROOT/config/includes.chroot/usr/lib/ai-pendrive/common.sh"
export PATH="$TMP/bin:$BIN:$PATH"
fail() { printf 'TEST FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'TEST OK: %s\n' "$*"; }

export AI_VAULT_PASSPHRASE="phase2-pass"
ai-vault init >/dev/null
ai-vault autolock 60 >/dev/null
ai-vault unlock >/dev/null
ai-vault add TOKEN "value with space" >/dev/null
eval "$(ai-vault env bash)"
[[ "$TOKEN" == "value with space" ]] || fail "bash env quoting"
unset TOKEN
ai-vault env fish | grep -q "set -gx TOKEN 'value with space'" || fail "fish env quoting"
out="$(ai-vault exec -- sh -c 'printf "%s" "$TOKEN"')"
[[ "$out" == "value with space" ]] || fail "vault exec failed: $out"
now="$(date +%s)"
AI_VAULT_NOW=$((now + 120)) ai-vault get TOKEN >/dev/null 2>&1 \
  && fail "expired vault session accepted" || true
out="$(ai-vault status)"
grep -qx 'session=locked' <<< "$out" || fail "auto-lock did not clear session"
pass "ai-vault auto-lock, env quoting, exec"

export AI_MEM_MB=4096
ai-env node bash | grep -qx 'export NODE_OPTIONS=--max-old-space-size=1024' || fail "node env bash sizing"
ai-env node fish | grep -qx "set -gx NODE_OPTIONS '--max-old-space-size=1024'" || fail "node env fish sizing"
out="$(AI_MEM_MB=256 ai-env show)"
grep -q '^NODE_OPTIONS=--max-old-space-size=512$' <<< "$out" || fail "node env min size"
ai-env show | grep -q '^vault_session=' || fail "ai-env show missing vault state"
pass "ai-env conditional Node sizing"

out="$(ai-mount paths)"
grep -qx "data_root=$AI_DATA_ROOT" <<< "$out" || fail "ai-mount paths"
out="$(ai-storage paths)"
grep -qx "projects=$AI_DATA_ROOT/Projects" <<< "$out" || fail "ai-storage paths"
ai-storage ensure-paths >/dev/null
[[ -d "$AI_DATA_ROOT/Documents" && -d "$AI_DATA_ROOT/Models" ]] || fail "storage ensure-paths"
cat > "$TMP/bin/lsblk" <<'EOF'
#!/bin/bash
echo 'NAME="/dev/sdb1" FSTYPE="ext4" LABEL="DATA" SIZE="8G" MOUNTPOINT=""'
echo 'NAME="/dev/sdc" FSTYPE="" LABEL="" SIZE="16G" MOUNTPOINT=""'
EOF
chmod +x "$TMP/bin/lsblk"
out="$(ai-mount list)"
grep -q '/dev/sdb1' <<< "$out" || fail "unmounted partition not visible"
grep -q '/dev/sdc' <<< "$out" || fail "unformatted device not visible"
ai-mount mount /dev/not-a-device >/dev/null 2>&1 && fail "invalid mount accepted" || true
pass "ai-mount universal paths and device visibility"

printf 'payload\n' > "$TMP/file.bin"
sum="$(sha256sum "$TMP/file.bin" | awk '{print $1}')"
printf '%s  file.bin\n' "$sum" > "$TMP/file.bin.sha256"
ai-stick verify "$TMP/file.bin" | grep -q 'checksum verified' || fail "ai-stick verify"
printf 'bad\n' > "$TMP/file.bin.sha256"
ai-stick verify "$TMP/file.bin" >/dev/null 2>&1 && fail "ai-stick bad checksum accepted" || true
mkdir -p "$TMP/src" "$TMP/dest"
printf 'data\n' > "$TMP/src/a.txt"
ai-stick backup "$TMP/src" "$TMP/dest" >/dev/null
[[ -f "$TMP/dest/a.txt" ]] || fail "ai-stick backup failed"
ai-stick backup "$TMP/src" "$TMP/src" >/dev/null 2>&1 && fail "same-dir backup accepted" || true
pass "ai-stick verify and safe backup"

for c in tailscale systemctl sudo; do
  cat > "$TMP/bin/$c" <<EOF
#!/bin/bash
printf '%s %s\\n' "$c" "\$*" >> "$TMP/tailscale.log"
[[ "$c" == systemctl && "\$1" == is-enabled ]] && echo disabled
[[ "$c" == systemctl && "\$1" == is-active ]] && echo inactive
exit 0
EOF
  chmod +x "$TMP/bin/$c"
done
out="$(ai-tailscale status)"
grep -qx 'tailscale=available' <<< "$out" || fail "tailscale status"
ai-tailscale up --login-server example.invalid >/dev/null
grep -q 'systemctl start tailscaled.service' "$TMP/tailscale.log" || fail "tailscale service start missing"
grep -q 'tailscale up --login-server example.invalid' "$TMP/tailscale.log" || fail "tailscale up missing"
ai-tailscale enable-persistent >/dev/null
grep -q 'systemctl enable tailscaled.service' "$TMP/tailscale.log" || fail "tailscale persistent enable missing"
pass "ai-tailscale manual actions"

printf 'All Phase 2 helper tests passed\n'
