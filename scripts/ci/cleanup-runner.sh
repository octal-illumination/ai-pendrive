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
avail_kb="$(df --output=avail / | tail -1 | tr -d ' ')"
threshold_kb=$((30 * 1024 * 1024))
if (( avail_kb >= threshold_kb )); then
  log "disk cleanup skipped: $((avail_kb / 1024 / 1024)) GiB available on /"
  exit 0
fi
for dir in /opt/hostedtoolcache /usr/local/lib/android /usr/share/dotnet \
           /usr/local/.ghcup /opt/ghc /usr/local/share/boost /usr/local/share/chromium; do
  if [[ -e "$dir" ]]; then
    sudo rm -rf -- "$dir" || true
  fi
done
if command -v docker >/dev/null 2>&1; then
  sudo docker system prune -af --volumes >/dev/null 2>&1 || true
fi
sudo apt-get clean >/dev/null 2>&1 || true
sudo rm -rf /var/lib/apt/lists/* >/dev/null 2>&1 || true
df -h /
