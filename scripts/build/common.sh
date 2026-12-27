#!/bin/bash
# Note: This code is purely AI-generated.
# Shared helpers for ai-pendrive build, signing, and release scripts.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
export AI_PENDRIVE_ROOT="$ROOT"

log() { printf '[ai-pendrive] %s\n' "$*" >&2; }
die() { printf '[ai-pendrive] ERROR: %s\n' "$*" >&2; exit 1; }

require_cmd() {
  local cmd
  for cmd in "$@"; do
    command -v "$cmd" >/dev/null 2>&1 || die "missing required command: $cmd"
  done
}

require_file() {
  [[ -f "$1" ]] || die "missing required file: $1"
}

require_dir() {
  [[ -d "$1" ]] || die "missing required directory: $1"
}

ensure_clean_dir() {
  local dir="$1"
  [[ -n "$dir" && "$dir" != "/" ]] || die "refusing unsafe directory: $dir"
  rm -rf -- "$dir"
  mkdir -p -- "$dir"
}

iso_timestamp() { date -u +%Y-%m-%dT%H:%M:%SZ; }
file_sha256() { sha256sum "$1" | awk '{print $1}'; }

is_isolated_build_env() {
  [[ "${AI_PENDRIVE_BUILD_ENV:-}" == "1" ]] && return 0
  if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    [[ "${ID:-}" == "debian" && "${VERSION_ID:-}" == "13" ]] && return 0
  fi
  return 1
}

split_limit_mib() {
  # Keep each release asset below GitHub's 2 GiB per-asset limit.
  local mib="${AI_PENDRIVE_CHUNK_MIB:-1900}"
  [[ "$mib" =~ ^[0-9]+$ ]] || die "AI_PENDRIVE_CHUNK_MIB must be numeric"
  (( mib > 0 && mib < 2048 )) || die "chunk size must be between 1 and 2047 MiB"
  printf '%s' "$mib"
}

split_limit_bytes() {
  printf '%sM' "$(split_limit_mib)"
}
