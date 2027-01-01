#!/bin/bash
# Note: This code is purely AI-generated.
# Offline Phase 5 tests: browsers, compat prefixes, sharing/remote, VMs, agent/app.

set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
export HOME="$TMP/home" XDG_RUNTIME_DIR="$TMP/run" XDG_CONFIG_HOME="$TMP/config"
export AI_STATE_DIR="$TMP/state" AI_ETC_DIR="$TMP/etc"
mkdir -p "$HOME" "$XDG_RUNTIME_DIR" "$XDG_CONFIG_HOME" "$AI_STATE_DIR" "$AI_ETC_DIR" "$TMP/bin"
chmod 700 "$XDG_RUNTIME_DIR"
BIN="$ROOT/config/includes.chroot/usr/local/bin"
export AI_PENDRIVE_COMMON="$ROOT/config/includes.chroot/usr/lib/ai-pendrive/common.sh"
export AI_CHOOSER_DIR="$ROOT/config/chooser"
export PATH="$TMP/bin:$BIN:$PATH"
fail() { printf 'TEST FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'TEST OK: %s\n' "$*"; }
expect_fail() { if "$@" >/dev/null 2>&1; then fail "command unexpectedly succeeded: $*"; fi; }

for c in firefox-esr chromium torsocks wg-quick systemctl sudo ip \
         xfreerdp ifuse jmtpfs kdeconnect-cli bluetoothctl \
         winetricks virt-install qemu-system-x86_64 virsh virt-manager virt-viewer swtpm; do
  cat > "$TMP/bin/$c" <<STUB
#!/bin/bash
printf '%s %s\\n' "$c" "\$*" >> "$TMP/calls.log"
exit 0
STUB
  chmod +x "$TMP/bin/$c"
done
export AI_NET_DRY_RUN=1

out="$(ai-browser --browser firefox-esr --egress direct https://example.com)"
grep -q 'DRY-RUN: .*/firefox-esr --profile .*/\.ai-browser/direct/firefox-esr https://example.com' <<< "$out" \
  || fail "firefox profile launch: $out"
out="$(ai-browser --browser chromium --egress tor https://example.org)"
grep -q 'DRY-RUN: torsocks .*chromium --user-data-dir=.*/.ai-browser/tor/chromium https://example.org' <<< "$out" \
  || fail "tor chromium profile launch: $out"
expect_fail ai-browser --browser not-real
pass "ai-browser per-egress isolated profiles"

ai-chooser add "Phase Five App" "https://example.com/path?q=1" >/dev/null
desktop="$HOME/.local/share/applications/ai-custom-Phase-Five-App.desktop"
[[ -f "$desktop" ]] || fail "custom app desktop entry missing"
grep -q 'Exec=xdg-open "https://example.com/path?q=1"' "$desktop" || fail "custom app Exec missing"
ai-chooser list-custom | grep -q 'ai-custom-Phase-Five-App.desktop' || fail "list-custom missing"
ai-chooser remove "Phase Five App" >/dev/null
[[ ! -e "$desktop" ]] || fail "custom app not removed"
expect_fail ai-chooser add "Bad" "javascript:alert(1)"
pass "ai-chooser custom add/list/remove and URL validation"

export AI_COMPAT_ROOT="$TMP/compat"
export WINEPREFIX="$AI_COMPAT_ROOT/wineprefix"
mkdir -p "$WINEPREFIX/drive_c"
printf 'v1\n' > "$WINEPREFIX/drive_c/app.txt"
ai-compat backup first >/dev/null
[[ -f "$AI_COMPAT_ROOT/snapshots/first.tar.gz" ]] || fail "compat backup missing"
rm -f "$WINEPREFIX/drive_c/app.txt"
expect_fail ai-compat rollback first
ai-compat rollback first --confirm >/dev/null
[[ "$(cat "$WINEPREFIX/drive_c/app.txt")" == "v1" ]] || fail "compat rollback did not restore"
ai-compat snapshots | grep -qx 'first.tar.gz' || fail "compat snapshots listing"
out="$(ai-compat launch winetricks --version)"
grep -q 'DRY-RUN: .*winetricks --version' <<< "$out" || fail "compat launch egress wrapper: $out"
pass "ai-compat prefix backup/rollback and egress launch"

out="$(ai-share status)"
grep -q '^kdeconnect-cli=available$' <<< "$out" || fail "share status missing kdeconnect"
grep -q '^ifuse=available$' <<< "$out" || fail "share status missing ifuse"
out="$(ai-remote status)"
grep -q '^xfreerdp=available$' <<< "$out" || fail "remote status missing xfreerdp"
out="$(ai-remote rdp /v:example.invalid)"
grep -q 'DRY-RUN: .*xfreerdp /v:example.invalid' <<< "$out" || fail "remote rdp launcher: $out"
out="$(ai-remote mac)"
grep -q 'user-provided Mac' <<< "$out" || fail "remote mac instructions"
pass "ai-share and ai-remote status/launchers"

printf 'fake-iso\n' > "$TMP/fake.iso"
ai-vm create --name win11 --type windows --iso "$TMP/fake.iso" --dir "$TMP/vms" \
  --tpm --firmware uefi --network network=default,model=virtio >/dev/null
grep -q -- '--name win11' "$TMP/calls.log" || fail "vm name missing"
grep -q -- '--tpm backend.type=emulator,backend.version=2.0' "$TMP/calls.log" || fail "vm tpm missing"
grep -q -- '--boot uefi' "$TMP/calls.log" || fail "vm uefi missing"
expect_fail ai-vm create --name badmem --iso "$TMP/fake.iso" --memory 100
expect_fail ai-vm create --name badtype --iso "$TMP/fake.iso" --type plan9
pass "ai-vm typed guest, TPM/UEFI args, and validation"

printf 'AI_MODE="persistent"\n' > "$AI_STATE_DIR/boot.env"
out="$(ai-agent status)"
grep -q '^mode=persistent$' <<< "$out" || fail "agent status mode"
out="$(ai-agent env)"
grep -q 'ai-run --egress' <<< "$out" || fail "agent env guidance"
out="$(ai-app list)"
grep -q '^category,surface,application' <<< "$out" || fail "ai-app list catalog"
pass "ai-agent and ai-app wrappers"

printf 'All Phase 5 helper tests passed\n'
