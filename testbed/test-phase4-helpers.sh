#!/bin/bash
# Note: This code is purely AI-generated.
# Offline Phase 4 tests: window modes, boot minimalism, wallpapers, control actions.

set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
export HOME="$TMP/home" XDG_RUNTIME_DIR="$TMP/run" XDG_CONFIG_HOME="$TMP/config"
export AI_STATE_DIR="$TMP/state" AI_ETC_DIR="$TMP/etc" AI_WALLPAPER_DIR="$TMP/walls"
mkdir -p "$HOME" "$XDG_RUNTIME_DIR" "$XDG_CONFIG_HOME" "$AI_STATE_DIR" "$AI_ETC_DIR" \
  "$AI_WALLPAPER_DIR" "$TMP/bin"
chmod 700 "$XDG_RUNTIME_DIR"
BIN="$ROOT/config/includes.chroot/usr/local/bin"
export AI_PENDRIVE_COMMON="$ROOT/config/includes.chroot/usr/lib/ai-pendrive/common.sh"
export PATH="$TMP/bin:$BIN:$PATH"
fail() { printf 'TEST FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'TEST OK: %s\n' "$*"; }
expect_fail() { if "$@" >/dev/null 2>&1; then fail "command unexpectedly succeeded: $*"; fi; }

for c in xfconf-query swaymsg systemctl; do
  cat > "$TMP/bin/$c" <<STUB
#!/bin/bash
printf '%s %s\\n' "$c" "\$*" >> "$TMP/calls.log"
if [[ "$c" == xfconf-query && "\$1" == -c && "\$2" == xfce4-desktop && "\$3" == -l ]]; then
  echo "/backdrop/screen0/monitor0/workspace0/last-image"
fi
if [[ "$c" == systemctl && "\$1" == is-enabled ]]; then
  if grep -qx "\${2:-}" "$TMP/enabled_units" 2>/dev/null; then echo enabled; else echo disabled; fi
fi
exit 0
STUB
  chmod +x "$TMP/bin/$c"
done

export AI_DESKTOP=xfce
ai-window-mode status | grep -q '^mode=free desktop=xfce$' || fail "default window mode"
ai-window-mode set floating >/dev/null
grep -qx floating "$XDG_CONFIG_HOME/ai-pendrive/window-mode" || fail "window mode not saved"
grep -q 'tile_on_move -s false' "$TMP/calls.log" || fail "xfce floating mode not applied"
ai-window-mode set tiled >/dev/null
grep -q 'tile_on_move -s true' "$TMP/calls.log" || fail "xfce tiled mode not applied"
out="$(ai-window-mode toggle)"
[[ -z "$out" ]] || fail "toggle should be quiet"
ai-window-mode status | grep -q '^mode=free ' || fail "toggle cycle failed"
export AI_DESKTOP=sway
ai-window-mode set floating >/dev/null
grep -q 'swaymsg \[app_id="\.\*"\] floating enable' "$TMP/calls.log" || fail "sway floating not applied"
expect_fail ai-window-mode set bad
pass "ai-window-mode state and desktop apply"

: > "$TMP/enabled_units"
ai-boot-minimal check | grep -q 'BOOT MINIMAL OK' || fail "boot minimal clean check"
echo tor.service > "$TMP/enabled_units"
expect_fail ai-boot-minimal check
pass "ai-boot-minimal detects optional boot services"

printf '<svg/>\n' > "$AI_WALLPAPER_DIR/a.svg"
printf '<svg/>\n' > "$AI_WALLPAPER_DIR/b.svg"
out="$(ai-wallpaper list)"
if ! grep -q 'a.svg' <<< "$out" || ! grep -q 'b.svg' <<< "$out"; then
  fail "wallpaper list"
fi
ai-wallpaper set a.svg >/dev/null
[[ "$(cat "$HOME/.ai-wallpaper")" == "$AI_WALLPAPER_DIR/a.svg" ]] || fail "wallpaper state"
ai-wallpaper cycle >/dev/null
[[ "$(cat "$HOME/.ai-wallpaper")" == "$AI_WALLPAPER_DIR/b.svg" ]] || fail "wallpaper cycle"
ai-wallpaper random >/dev/null
grep -q 'last-image' "$TMP/calls.log" || fail "wallpaper apply not called"
ai-wallpaper auto 60 >/dev/null
[[ -f "$HOME/.config/systemd/user/ai-wallpaper.timer" ]] || fail "wallpaper timer unit missing"
grep -q 'systemctl --user enable --now ai-wallpaper.timer' "$TMP/calls.log" || fail "timer not enabled"
expect_fail ai-wallpaper auto 10
ai-wallpaper auto off >/dev/null
ai-wallpaper auto status | grep -qx 'wallpaper_auto=off' || fail "wallpaper auto off state"
pass "ai-wallpaper set/cycle/random/auto"

out="$(ai-control --list-actions)"
for action in window-mode boot-minimal wallpaper-random dns-set vault-unlock mount storage-check; do
  grep -qx "$action" <<< "$out" || fail "control action missing: $action"
done
pass "control center action catalog includes GUI/TUI/CLI operations"

printf 'AI_MODE="ephemeral"\nAI_IPV6="0"\nAI_MAC="random"\nAI_SECURE_BOOT="enabled"\nAI_ROOT_INTEGRITY="signed-verity"\n' \
  > "$AI_STATE_DIR/boot.env"
out="$(ai-tray --json)"
python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert d["text"]=="AI" and d["class"]=="full" and "assurance=full" in d["tooltip"]' "$out"
pass "ai-tray JSON panel status output"

printf 'All Phase 4 helper tests passed\n'
