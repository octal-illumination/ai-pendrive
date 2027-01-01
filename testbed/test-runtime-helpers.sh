#!/bin/bash
# Note: This code is purely AI-generated.
# Offline tests for ai-* runtime helpers without root or real devices.

set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
export HOME="$TMP/home" XDG_RUNTIME_DIR="$TMP/run" AI_STATE_DIR="$TMP/state" \
  AI_ETC_DIR="$TMP/etc"
export AI_PENDRIVE_COMMON="$ROOT/config/includes.chroot/usr/lib/ai-pendrive/common.sh"
export AI_WALLPAPER_DIR="$TMP/wallpapers"
mkdir -p "$HOME" "$XDG_RUNTIME_DIR" "$AI_STATE_DIR" "$AI_WALLPAPER_DIR" "$TMP/bin"
chmod 700 "$XDG_RUNTIME_DIR"
BIN="$ROOT/config/includes.chroot/usr/local/bin"
export PATH="$TMP/bin:$BIN:$PATH"
fail() { printf 'TEST FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'TEST OK: %s\n' "$*"; }

SIGN_DIR="$TMP/bootsign"
mkdir -p "$SIGN_DIR"
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 \
  -out "$SIGN_DIR/key.pem" >/dev/null 2>&1
openssl req -new -x509 -key "$SIGN_DIR/key.pem" -subj /CN=ai-pendrive-test \
  -days 1 -out "$SIGN_DIR/cert.pem" >/dev/null 2>&1
export AI_BOOT_CERT="$SIGN_DIR/cert.pem"
b64url_sign() {
  printf '%s' "$1" | openssl dgst -sha256 -sign "$SIGN_DIR/key.pem" \
    | base64 | tr -d '\n' | tr '+/' '-_' | tr -d '='
}

export AI_VAULT_PASSPHRASE="smoke-vault-pass"
bash "$BIN/ai-vault" init >/dev/null
bash "$BIN/ai-vault" unlock >/dev/null
bash "$BIN/ai-vault" add API_KEY "secret-value" >/dev/null
bash "$BIN/ai-vault" list | grep -qx API_KEY || fail "vault list missing key"
[[ "$(bash "$BIN/ai-vault" get API_KEY)" == "secret-value" ]] || fail "vault get mismatch"
bash "$BIN/ai-vault" remove API_KEY >/dev/null
bash "$BIN/ai-vault" list | grep -qx API_KEY && fail "vault remove failed" || true
bash "$BIN/ai-vault" lock >/dev/null
status_out="$(bash "$BIN/ai-vault" status)"
grep -qx "session=locked" <<< "$status_out" || fail "vault lock failed"
pass "ai-vault init/unlock/add/list/get/remove/lock"

bash "$BIN/ai-dns" print quad9 | grep -q '^DNS=9.9.9.9#dns.quad9.net' || fail "quad9 print failed"
bash "$BIN/ai-dns" print custom 192.0.2.53 | grep -q '^DNS=192.0.2.53$' || fail "custom print failed"
bash "$BIN/ai-dns" print bogus >/dev/null 2>&1 && fail "unknown DNS profile accepted" || true
pass "ai-dns resolver profiles"

bash "$BIN/ai-chooser" add "Test App" "https://example.com" >/dev/null
grep -q 'Exec=xdg-open "https://example.com"' \
  "$HOME/.local/share/applications/ai-custom-Test-App.desktop" || fail "chooser add failed"
pass "ai-chooser custom app creation"

out="$(bash "$BIN/ai-run" --egress direct -- sh -c 'echo RUN_OK')"
[[ "$out" == "RUN_OK" ]] || fail "ai-run direct failed: $out"
pass "ai-run direct egress"

cat > "$TMP/bin/lsblk" <<'EOF'
#!/bin/bash
echo 'NAME="/dev/sdb1" FSTYPE="ext4" LABEL="DATA" SIZE="8G" MOUNTPOINT=""'
EOF
chmod +x "$TMP/bin/lsblk"
bash "$BIN/ai-mount" list | grep -q '/dev/sdb1' || fail "ai-mount list failed"
pass "ai-mount device listing"

printf '<svg/>\n' > "$AI_WALLPAPER_DIR/test.svg"
bash "$BIN/ai-wallpaper" list | grep -q 'test.svg' || fail "ai-wallpaper list failed"
bash "$BIN/ai-wallpaper" set test.svg >/dev/null 2>&1
[[ "$(cat "$HOME/.ai-wallpaper")" == "$AI_WALLPAPER_DIR/test.svg" ]] || fail "ai-wallpaper set failed"
pass "ai-wallpaper list/set"

mkdir -p "$TMP/proc/net/ipv6/conf/all" "$TMP/proc/net/ipv6/conf/default" \
  "$TMP/sysctl" "$TMP/nm" "$TMP/etc" "$TMP/efivars"
printf '1\n' > "$TMP/proc/net/ipv6/conf/all/disable_ipv6"
printf '1\n' > "$TMP/proc/net/ipv6/conf/default/disable_ipv6"
printf 'boot=live components ai.mode=ephemeral\n' > "$TMP/cmdline"
AI_CMDLINE_PATH="$TMP/cmdline" AI_SYS_PREFIX="$TMP/proc" \
  AI_SYSCTL_DIR="$TMP/sysctl" AI_NM_RUN_DIR="$TMP/nm" AI_EFIVAR_DIR="$TMP/efivars" \
  AI_SYSTEMD_RUN_DIR="$TMP/systemd-run" \
  bash "$BIN/ai-boot-setup" >/dev/null 2>&1
grep -q '^AI_MODE="ephemeral"' "$AI_STATE_DIR/boot.env" || fail "boot setup default mode"
grep -q '^AI_MAC="random"' "$AI_STATE_DIR/boot.env" || fail "boot setup default MAC"
grep -q '^AI_SECURE_BOOT="disabled"' "$AI_STATE_DIR/boot.env" || fail "boot setup default Secure Boot state"
grep -q '^AI_ROOT_INTEGRITY="unverified"' "$AI_STATE_DIR/boot.env" || fail "boot setup default root integrity"
grep -q '^assurance=reduced$' "$TMP/etc/boot-mode.env" || fail "boot setup reduced assurance report"
grep -q 'disable_ipv6=1' "$TMP/sysctl/90-ai-ipv6.conf" || fail "boot setup IPv6 deny default"
[[ "$(cat "$TMP/proc/net/ipv6/conf/all/disable_ipv6")" == "1" ]] || fail "boot setup proc IPv6 deny"
bash "$BIN/ai-tray" --status 2>"$TMP/tray.err" | grep -q 'assurance=reduced' \
  || fail "tray reduced assurance status"
grep -q 'WARNING: reduced assurance' "$TMP/tray.err" || fail "tray reduced assurance warning"
printf '\007\000\000\000\001' > "$TMP/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c"
printf 'boot=live components ai.mode=ephemeral dm-verity-enforce-roothash-signature\n' > "$TMP/cmdline"
AI_CMDLINE_PATH="$TMP/cmdline" AI_SYS_PREFIX="$TMP/proc" \
  AI_SYSCTL_DIR="$TMP/sysctl" AI_NM_RUN_DIR="$TMP/nm" AI_EFIVAR_DIR="$TMP/efivars" \
  AI_SYSTEMD_RUN_DIR="$TMP/systemd-run" \
  bash "$BIN/ai-boot-setup" >/dev/null 2>&1
grep -q '^AI_SECURE_BOOT="enabled"' "$AI_STATE_DIR/boot.env" || fail "boot setup Secure Boot detection"
grep -q '^AI_ROOT_INTEGRITY="signed-verity"' "$AI_STATE_DIR/boot.env" || fail "boot setup signed verity detection"
grep -q '^assurance=full$' "$TMP/etc/boot-mode.env" || fail "boot setup full assurance report"
bash "$BIN/ai-tray" --status 2>/dev/null | grep -q 'assurance=full' || fail "tray full assurance status"
printf 'boot=live components ai.mode=persistent ai.ipv6=1 ai.sig.ipv6=%s ai.mac=stable ai.sig.mac=%s\n' \
  "$(b64url_sign 'ai.ipv6=1')" "$(b64url_sign 'ai.mac=stable')" > "$TMP/cmdline"
AI_CMDLINE_PATH="$TMP/cmdline" AI_SYS_PREFIX="$TMP/proc" \
  AI_SYSCTL_DIR="$TMP/sysctl" AI_NM_RUN_DIR="$TMP/nm" AI_EFIVAR_DIR="$TMP/efivars" \
  AI_SYSTEMD_RUN_DIR="$TMP/systemd-run" \
  bash "$BIN/ai-boot-setup" >/dev/null 2>&1
grep -q '^AI_MODE="persistent"' "$AI_STATE_DIR/boot.env" || fail "boot setup persistent mode"
grep -q '^AI_IPV6="1"' "$AI_STATE_DIR/boot.env" || fail "boot setup IPv6 override"
grep -q 'ethernet.cloned-mac-address=stable' "$TMP/nm/90-ai-mac.conf" || fail "boot setup MAC override"
[[ "$(cat "$TMP/proc/net/ipv6/conf/all/disable_ipv6")" == "0" ]] || fail "boot setup proc IPv6 override"
printf 'boot=live components ai.mode=snapshot\n' > "$TMP/cmdline"
AI_CMDLINE_PATH="$TMP/cmdline" AI_SYS_PREFIX="$TMP/proc" \
  AI_SYSCTL_DIR="$TMP/sysctl" AI_NM_RUN_DIR="$TMP/nm" AI_EFIVAR_DIR="$TMP/efivars" \
  AI_SYSTEMD_RUN_DIR="$TMP/systemd-run" \
  bash "$BIN/ai-boot-setup" >/dev/null 2>&1
grep -q '^AI_MODE="snapshot"' "$AI_STATE_DIR/boot.env" || fail "boot setup snapshot mode"
pass "ai-boot-setup boot modes and signed overrides"

printf 'boot=live components ai.mode=ephemeral ai.ipv6=1 ai.mac=stable\n' > "$TMP/cmdline"
AI_CMDLINE_PATH="$TMP/cmdline" AI_SYS_PREFIX="$TMP/proc" \
  AI_SYSCTL_DIR="$TMP/sysctl" AI_NM_RUN_DIR="$TMP/nm" AI_EFIVAR_DIR="$TMP/efivars" \
  AI_SYSTEMD_RUN_DIR="$TMP/systemd-run" \
  bash "$BIN/ai-boot-setup" >/dev/null 2>"$TMP/unsigned.err"
grep -q '^AI_IPV6="0"' "$AI_STATE_DIR/boot.env" || fail "unsigned IPv6 override was accepted"
grep -q '^AI_MAC="random"' "$AI_STATE_DIR/boot.env" || fail "unsigned MAC override was accepted"
grep -q 'disable_ipv6=1' "$TMP/sysctl/90-ai-ipv6.conf" || fail "unsigned IPv6 override not denied"
grep -q 'unsigned or invalid ai.ipv6 override ignored' "$TMP/unsigned.err" \
  || fail "unsigned IPv6 override warning missing"
printf 'boot=live components ai.mode=ephemeral ai.mac=stable ai.sig.mac=%s\n' \
  "$(b64url_sign 'ai.mac=permanent')" > "$TMP/cmdline"
AI_CMDLINE_PATH="$TMP/cmdline" AI_SYS_PREFIX="$TMP/proc" \
  AI_SYSCTL_DIR="$TMP/sysctl" AI_NM_RUN_DIR="$TMP/nm" AI_EFIVAR_DIR="$TMP/efivars" \
  AI_SYSTEMD_RUN_DIR="$TMP/systemd-run" \
  bash "$BIN/ai-boot-setup" >/dev/null 2>&1
grep -q '^AI_MAC="random"' "$AI_STATE_DIR/boot.env" \
  || fail "mismatched MAC signature was accepted"
pass "ai-boot-setup rejects unsigned and mismatched overrides"

printf 'boot=live components ai.mode=rescue\n' > "$TMP/cmdline"
AI_CMDLINE_PATH="$TMP/cmdline" AI_SYS_PREFIX="$TMP/proc" \
  AI_SYSCTL_DIR="$TMP/sysctl" AI_NM_RUN_DIR="$TMP/nm" AI_EFIVAR_DIR="$TMP/efivars" \
  AI_SYSTEMD_RUN_DIR="$TMP/systemd-run" \
  bash "$BIN/ai-boot-setup" >/dev/null 2>&1
[[ -L "$TMP/systemd-run/NetworkManager.service" && "$(readlink "$TMP/systemd-run/NetworkManager.service")" == /dev/null ]] \
  || fail "rescue mode did not mask NetworkManager"
[[ -L "$TMP/systemd-run/lightdm.service" ]] || fail "rescue mode did not mask display manager"
pass "rescue mode masks network/display services for this boot"

printf 'boot=live components ai.mode=wipe\n' > "$TMP/cmdline"
AI_CMDLINE_PATH="$TMP/cmdline" AI_SYS_PREFIX="$TMP/proc" \
  AI_SYSCTL_DIR="$TMP/sysctl" AI_NM_RUN_DIR="$TMP/nm" AI_EFIVAR_DIR="$TMP/efivars" \
  AI_SYSTEMD_RUN_DIR="$TMP/systemd-run" \
  bash "$BIN/ai-boot-setup" >/dev/null 2>&1
[[ -f "$AI_STATE_DIR/wipe-pending" ]] || fail "wipe mode did not record pending marker"
[[ ! -e "$AI_STATE_DIR/boot.env" ]] && fail "boot.env missing in wipe mode" || true
grep -q '^AI_MODE="wipe"' "$AI_STATE_DIR/boot.env" || fail "wipe mode not recorded"
pass "wipe mode records explicit-confirmation marker without erasing"

printf 'root=/dev/sdb1 quiet\n' > "$TMP/cmdline-installed"
AI_CMDLINE_PATH="$TMP/cmdline-installed" AI_SYS_PREFIX="$TMP/proc" \
  AI_SYSCTL_DIR="$TMP/sysctl" AI_NM_RUN_DIR="$TMP/nm" AI_EFIVAR_DIR="$TMP/efivars" \
  AI_SYSTEMD_RUN_DIR="$TMP/systemd-run" \
  bash "$BIN/ai-boot-setup" >/dev/null 2>&1
grep -q '^AI_MODE="installed"' "$AI_STATE_DIR/boot.env" || fail "boot setup installed mode"
pass "ai-boot-setup detects installed USB boot mode"

cat > "$TMP/bin/journalctl" <<'EOF'
#!/bin/bash
printf 'journalctl %s\n' "$*" >> "$TEST_JOURNAL_LOG"
echo "Archived and active journals take up 12M in the file system."
EOF
chmod +x "$TMP/bin/journalctl"
export TEST_JOURNAL_LOG="$TMP/journal.log"
export AI_LOG_DIR="$TMP/ai-logs" AI_STORAGE_PATH="$TMP" AI_MIN_FREE_MB=1
mkdir -p "$AI_LOG_DIR"
printf 'old\n' > "$AI_LOG_DIR/old.log"
touch -d '10 days ago' "$AI_LOG_DIR/old.log"
printf 'new\n' > "$AI_LOG_DIR/new.log"
out="$(ai-storage status)"
grep -q 'journal_limits=' <<< "$out" || fail "ai-storage status"
ai-storage check | grep -q '^storage ok:' || fail "ai-storage check"
ai-storage prune >/dev/null 2>&1
[[ ! -e "$AI_LOG_DIR/old.log" && -e "$AI_LOG_DIR/new.log" ]] || fail "ai-storage prune age rule"
grep -q -- '--vacuum-size=256M --vacuum-time=7d' "$TEST_JOURNAL_LOG" || fail "ai-storage journal vacuum args"
AI_MIN_FREE_MB=$((1024 * 1024 * 1024)) ai-storage check >/dev/null 2>&1 \
  && fail "ai-storage low-space accepted" || true
pass "ai-storage status/check/prune limits"

cat > "$TMP/bin/virt-install" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$TEST_VM_LOG"
EOF
chmod +x "$TMP/bin/virt-install"
export TEST_VM_LOG="$TMP/vm.log"
printf 'fake-iso\n' > "$TMP/fake.iso"
bash "$BIN/ai-vm" create --name smoke --iso "$TMP/fake.iso" --dir "$TMP/vms" >/dev/null
grep -q -- '--name smoke' "$TEST_VM_LOG" || fail "ai-vm create missing name"
grep -q -- '--cdrom' "$TEST_VM_LOG" || fail "ai-vm create missing cdrom"
grep -q 'path=.*/smoke.qcow2' "$TEST_VM_LOG" || fail "ai-vm create missing disk"
bash "$BIN/ai-vm" create --name bad --iso "$TMP/missing.iso" >/dev/null 2>&1 \
  && fail "ai-vm accepted missing ISO" || true
vm_check="$(bash "$BIN/ai-vm" check)" || fail "ai-vm check failed"
grep -q 'uri=' <<< "$vm_check" || fail "ai-vm check missing uri"
android_status="$(bash "$BIN/ai-vm" android status)" || fail "ai-vm android status failed"
grep -q '^kvm=' <<< "$android_status" || fail "ai-vm android status missing kvm"
pass "ai-vm check/create/android status"

printf 'All runtime helper tests passed\n'
