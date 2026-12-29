#!/bin/bash
# Note: This code is purely AI-generated.
# Offline tests for ai-repo profiles and ai-checkpatch/ai-mock/ai-catalyst wrappers.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
export AI_PENDRIVE_COMMON="$ROOT/config/includes.chroot/usr/lib/ai-pendrive/common.sh"
export AI_REPO_COMMON="$ROOT/config/includes.chroot/usr/lib/ai-pendrive/repo-common.sh"
export AI_REPO_SHARE_DIR="$ROOT/config/includes.chroot/usr/share/ai-pendrive/repos"
export AI_REPO_ROOT="$TMP/root"
export AI_REPO_NO_UPDATE=1
BIN="$ROOT/config/includes.chroot/usr/local/bin"
export PATH="$TMP/bin:$BIN:$PATH"
mkdir -p "$AI_REPO_ROOT/usr/share/keyrings" "$AI_REPO_ROOT/usr/local/bin" \
  "$TMP/bin" "$TMP/checkpatch"
cp "$ROOT/config/includes.chroot/usr/share/keyrings/ai-qubes-os.gpg" \
  "$AI_REPO_ROOT/usr/share/keyrings/ai-qubes-os.gpg"
: > "$AI_REPO_ROOT/usr/share/keyrings/debian-archive-keyring.gpg"
fail() { printf 'TEST FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'TEST OK: %s\n' "$*"; }

list="$(ai-repo list)"
for id in debian-backports qubes-os google-android fedora-mock gentoo-catalyst kernel-checkpatch; do
  grep -Eq "^${id}[[:space:]]" <<< "$list" || fail "missing repo: $id"
done
grep -Eq '^debian-backports[[:space:]]+apt[[:space:]]+enabled[[:space:]]+low' <<< "$list" || fail "backports default state"
grep -Eq '^qubes-os[[:space:]]+apt[[:space:]]+disabled[[:space:]]+high' <<< "$list" || fail "qubes default state"
grep -Eq '^kernel-checkpatch[[:space:]]+builtin[[:space:]]+disabled[[:space:]]+low' <<< "$list" || fail "checkpatch default state"
show="$(ai-repo show qubes-os)"
grep -q '1B496066C096FE93D4CF0A6E720415900AB8C804' <<< "$show" || fail "qubes fingerprint missing"
grep -q 'deb.qubes-os.org' <<< "$show" || fail "qubes source missing"
pass "ai-repo list/show metadata and defaults"

ai-repo enable qubes-os >/dev/null 2>&1 && fail "high-risk enable skipped confirmation" || true
ai-repo enable qubes-os --yes >/dev/null 2>&1
src="$AI_REPO_ROOT/etc/apt/sources.list.d/ai-repo-qubes-os.sources"
grep -q '^URIs: https://deb.qubes-os.org/r4.3/vm/$' "$src" || fail "qubes source file URI"
grep -q '^Signed-By: /usr/share/keyrings/ai-qubes-os.gpg$' "$src" || fail "qubes signed-by"
grep -qx enabled "$AI_REPO_ROOT/etc/ai-pendrive/repos/qubes-os.state" || fail "qubes state"
ai-repo disable qubes-os >/dev/null 2>&1
[[ ! -e "$src" ]] || fail "qubes source not removed on disable"
grep -qx disabled "$AI_REPO_ROOT/etc/ai-pendrive/repos/qubes-os.state" || fail "qubes disabled state"
ai-repo enable debian-backports --yes >/dev/null 2>&1
src="$AI_REPO_ROOT/etc/apt/sources.list.d/ai-repo-debian-backports.sources"
grep -q '^Suites: trixie-backports$' "$src" || fail "backports suite"
grep -q '^Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg$' "$src" || fail "backports key"
ai-repo disable debian-backports >/dev/null 2>&1
[[ ! -e "$src" ]] || fail "backports source not removed"
pass "ai-repo apt enable/disable and signed sources"

cat > "$TMP/checkpatch/checkpatch.pl" <<'EOF'
use strict;
print "CHECKPATCH_OK @ARGV\n";
EOF
export AI_CHECKPATCH_DIR="$TMP/checkpatch"
grep -qx hyprland "$ROOT/profiles/desktop-hyprland/packages.list.chroot" || fail "hyprland profile missing"
grep -q -- '--backports true' "$ROOT/scripts/build/build-rootfs.sh" || fail "hyprland backports flag missing"
grep -q '^Suites: trixie-backports$' \
  "$ROOT/config/includes.chroot/etc/apt/sources.list.d/ai-repo-debian-backports.sources" \
  || fail "default backports source missing"
[[ -s "$ROOT/config/includes.chroot/usr/share/keyrings/ai-qubes-os.gpg" ]] || fail "qubes key missing"
ai-repo disable kernel-checkpatch >/dev/null 2>&1
ai-checkpatch --foo >/dev/null 2>&1 && fail "disabled ai-checkpatch ran" || true
ai-repo enable kernel-checkpatch --yes >/dev/null 2>&1
out="$(ai-checkpatch --foo)"
grep -q 'CHECKPATCH_OK --no-tree --foo' <<< "$out" || fail "ai-checkpatch args: $out"
pass "kernel-checkpatch wrapper enable/disable/args"

cat > "$TMP/bin/podman" <<'EOF'
#!/bin/bash
printf 'podman %s\n' "$*" >> "$TEST_PODMAN_LOG"
if [[ "${1:-}" == "image" ]]; then exit 1; fi
exit 0
EOF
chmod +x "$TMP/bin/podman"
export TEST_PODMAN_LOG="$TMP/podman.log"
ai-repo enable fedora-mock --yes >/dev/null 2>&1
ai-mock --version >/dev/null 2>&1
grep -q 'podman build.*fedora-mock' "$TEST_PODMAN_LOG" || fail "ai-mock image build"
grep -q 'mock --version' "$TEST_PODMAN_LOG" || fail "ai-mock exec"
grep -q -- '--privileged' "$TEST_PODMAN_LOG" || fail "ai-mock missing privileged"
ai-repo disable fedora-mock >/dev/null 2>&1
ai-mock --version >/dev/null 2>&1 && fail "disabled ai-mock ran" || true
: > "$TEST_PODMAN_LOG"
ai-repo enable gentoo-catalyst --yes >/dev/null 2>&1
ai-catalyst --version >/dev/null 2>&1
grep -q 'podman build.*gentoo-catalyst' "$TEST_PODMAN_LOG" || fail "ai-catalyst image build"
grep -q 'catalyst --version' "$TEST_PODMAN_LOG" || fail "ai-catalyst exec"
grep -q -- '--privileged' "$TEST_PODMAN_LOG" || fail "ai-catalyst missing privileged"
ai-repo disable gentoo-catalyst >/dev/null 2>&1
pass "fedora-mock and gentoo-catalyst container wrappers"

cat > "$TMP/bin/curl" <<'EOF'
#!/bin/bash
out=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -o) out="$2"; shift 2 ;;
    --retry) shift 2 ;;
    *) shift ;;
  esac
done
[[ -n "$out" ]] && printf 'fakezip' > "$out"
exit 0
EOF
cat > "$TMP/bin/sha1sum" <<'EOF'
#!/bin/bash
cat >/dev/null 2>&1 || true
printf '%s  -\n' "004febf4fc1c08a429c3a8bb9811ce5b48c69652"
exit 0
EOF
cat > "$TMP/bin/unzip" <<'EOF'
#!/bin/bash
dest=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -d) dest="$2"; shift 2 ;;
    *) shift ;;
  esac
done
mkdir -p "$dest/cmdline-tools/bin"
printf '#!/bin/sh\necho sdkmanager-stub\n' > "$dest/cmdline-tools/bin/sdkmanager"
printf '#!/bin/sh\necho avdmanager-stub\n' > "$dest/cmdline-tools/bin/avdmanager"
chmod +x "$dest/cmdline-tools/bin/"*
exit 0
EOF
cat > "$TMP/bin/java" <<'EOF'
#!/bin/bash
exit 0
EOF
chmod +x "$TMP/bin/curl" "$TMP/bin/sha1sum" "$TMP/bin/unzip" "$TMP/bin/java"
ai-repo enable google-android --yes >/dev/null 2>&1
grep -q '^export ANDROID_HOME="/opt/ai/tools/android-sdk"$' \
  "$AI_REPO_ROOT/etc/profile.d/ai-android-sdk.sh" || fail "android profile env"
[[ -x "$AI_REPO_ROOT/usr/local/bin/sdkmanager" ]] || fail "sdkmanager symlink missing"
grep -qx enabled "$AI_REPO_ROOT/etc/ai-pendrive/repos/google-android.state" || fail "android state"
ai-repo disable google-android >/dev/null 2>&1
[[ ! -e "$AI_REPO_ROOT/etc/profile.d/ai-android-sdk.sh" ]] || fail "android profile not removed"
[[ ! -e "$AI_REPO_ROOT/usr/local/bin/sdkmanager" ]] || fail "sdkmanager symlink not removed"
grep -qx disabled "$AI_REPO_ROOT/etc/ai-pendrive/repos/google-android.state" || fail "android disabled state"
pass "google-android SDK cmdline-tools SHA-1/stub install and disable"

printf 'All repository tool tests passed\n'
