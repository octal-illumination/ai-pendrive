#!/bin/bash
# Note: This code is purely AI-generated.
# Free disposable runner disk space before large image builds.

set -euo pipefail
# shellcheck source=../build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/../build/common.sh"

[[ "${AI_PENDRIVE_ALLOW_RUNNER_CLEANUP:-0}" == "1" ]] \
  || die "set AI_PENDRIVE_ALLOW_RUNNER_CLEANUP=1 on a disposable runner"
[[ "${GITHUB_ACTIONS:-}" == "true" ]] || die "refusing cleanup outside GitHub Actions"
df -h /
for dir in /opt/hostedtoolcache /usr/local/lib/android /usr/share/dotnet \
           /usr/local/.ghcup /opt/ghc /usr/local/share/boost /usr/local/share/chromium; do
  [[ -e "$dir" ]] && rm -rf -- "$dir"
done
if command -v docker >/dev/null 2>&1; then
  docker system prune -af --volumes >/dev/null 2>&1 || true
fi
apt-get clean >/dev/null 2>&1 || true
rm -rf /var/lib/apt/lists/* >/dev/null 2>&1 || true
df -h /
