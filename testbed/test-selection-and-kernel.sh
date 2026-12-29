#!/bin/bash
# Note: This code is purely AI-generated.
# Offline tests for software selection catalog/HTML/resolver and kernel config checks.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
fail() { printf 'TEST FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'TEST OK: %s\n' "$*"; }
CATALOG="$ROOT/config/chooser/software-catalog.json"
HTML="$ROOT/config/chooser/software-groups.html"
DEFAULT_SEL="$ROOT/config/software-selection.json"

python3 - "$CATALOG" "$HTML" "$DEFAULT_SEL" <<'PY'
import json, re, sys
from pathlib import Path
catalog = json.loads(Path(sys.argv[1]).read_text())
options = [o for g in catalog["groups"] for c in g["categories"] for o in c["options"]]
assert len(options) >= 40
assert all(len(c["options"]) >= 2 for g in catalog["groups"] for c in g["categories"])
ids = [o["id"] for o in options]
assert len(ids) == len(set(ids))
for g in catalog["groups"]:
    for c in g["categories"]:
        for o in c["options"]:
            assert isinstance(o.get("packages", []), list)
            assert isinstance(o.get("repos", []), list)
html = Path(sys.argv[2]).read_text()
for oid in ids:
    assert f"data-option='{oid}'" in html, oid
assert "Save software-selection.json" in html
assert "showSaveFilePicker" in html
assert "selected_options" in html
sel = json.loads(Path(sys.argv[3]).read_text())
assert sel["version"] == 1 and set(sel["selected_options"]) <= set(ids)
assert "hyprland" not in html.lower() or "desktop-hyprland" in html
PY
pass "software catalog groups/categories/options and HTML checkboxes/save"

python3 "$ROOT/scripts/build/resolve-selection.py" \
  --catalog "$CATALOG" --selection "$DEFAULT_SEL" \
  --output-packages "$TMP/pkgs.list" --output-repos "$TMP/repos.list" >/dev/null
grep -qx 'xfce4' "$TMP/pkgs.list" || fail "default selection missing xfce4"
grep -qx 'age' "$TMP/pkgs.list" || fail "default selection missing age"
grep -qx 'kernel-checkpatch' "$TMP/repos.list" || fail "default selection missing checkpatch repo"
grep -qx 'fedora-mock' "$TMP/repos.list" || fail "default selection missing mock repo"
grep -q '^# Note:' "$TMP/pkgs.list" || fail "generated package list header"

cat > "$TMP/sel-min.json" <<'JSON'
{"version": 1, "selected_options": ["desktop-hyprland", "repo-gentoo-catalyst"]}
JSON
python3 "$ROOT/scripts/build/resolve-selection.py" \
  --catalog "$CATALOG" --selection "$TMP/sel-min.json" \
  --output-packages "$TMP/min-pkgs.list" --output-repos "$TMP/min-repos.list" >/dev/null
grep -qx 'hyprland' "$TMP/min-pkgs.list" || fail "hyprland package missing"
grep -qx 'debian-backports' "$TMP/min-repos.list" || fail "hyprland repo missing"
grep -qx 'gentoo-catalyst' "$TMP/min-repos.list" || fail "catalyst repo missing"
[[ "$(grep -vc '^#' "$TMP/min-pkgs.list")" -gt 5 ]] || fail "minimal selection too small"

cat > "$TMP/sel-bad.json" <<'JSON'
{"version": 1, "selected_options": ["not-a-real-option"]}
JSON
python3 "$ROOT/scripts/build/resolve-selection.py" \
  --catalog "$CATALOG" --selection "$TMP/sel-bad.json" \
  --output-packages "$TMP/bad.list" --output-repos "$TMP/bad-repos.list" >/dev/null 2>&1 \
  && fail "unknown option accepted" || true
pass "selection resolver emits packages/repos and rejects unknown options"

grep -q -- '--debian-installer live' "$ROOT/scripts/build/build-rootfs.sh" || fail "live installer not enabled"
grep -q 'resolve-selection.py' "$ROOT/scripts/build/build-rootfs.sh" || fail "build-rootfs not processing selection"
grep -q 'cd "$WORK_DIR"' "$ROOT/scripts/build/build-rootfs.sh" || fail "build-rootfs lost workdir cd"
grep -q 'hardware-support.list.chroot' "$ROOT/scripts/build/build-rootfs.sh" || fail "hardware layer not appended"
grep -q 'debian-installer-launcher' "$ROOT/profiles/shared/hardware-support.list.chroot" || fail "installer launcher missing"
pass "build-rootfs wires selection, hardware layer, and live installer"

MANIFEST="$ROOT/config/includes.chroot/usr/share/ai-pendrive/kernel/required-config.txt"
CHECKER="$ROOT/config/includes.chroot/usr/lib/ai-pendrive/check-kernel-config.sh"
awk '!/^#/ && NF {print $0 "=m"}' "$MANIFEST" > "$TMP/config-ok"
bash "$CHECKER" "$TMP/config-ok" "$MANIFEST" | grep -q 'check passed' || fail "kernel checker rejected valid config"
grep -v '^CONFIG_KVM=' "$TMP/config-ok" > "$TMP/config-bad"
bash "$CHECKER" "$TMP/config-bad" "$MANIFEST" >/dev/null 2>&1 \
  && fail "kernel checker accepted missing KVM" || true
pass "kernel config manifest checker"
printf 'All selection/kernel tests passed\n'
