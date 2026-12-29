#!/bin/bash
# Note: This code is purely AI-generated.
# Shared state/config helpers for ai-repo and repository wrappers.
# shellcheck disable=SC2034 # repo conf fields are consumed by callers.

AI_REPO_SHARE_DIR="${AI_REPO_SHARE_DIR:-/usr/share/ai-pendrive/repos}"
AI_REPO_ROOT="${AI_REPO_ROOT:-}"
AI_REPO_STATE_DIR="${AI_REPO_STATE_DIR:-$AI_REPO_ROOT/etc/ai-pendrive/repos}"
AI_REPO_APT_DIR="${AI_REPO_APT_DIR:-$AI_REPO_ROOT/etc/apt/sources.list.d}"

ai_repo_file() {
  local id="$1" file
  [[ "$id" =~ ^[a-z0-9-]+$ ]] || ai_die "invalid repository id: $id"
  file="$AI_REPO_SHARE_DIR/$id.conf"
  [[ -r "$file" ]] || ai_die "unknown repository: $id"
  printf '%s\n' "$file"
}

ai_repo_ids() {
  local f
  for f in "$AI_REPO_SHARE_DIR"/*.conf; do
    [[ -r "$f" ]] || continue
    f="${f##*/}"
    printf '%s\n' "${f%.conf}"
  done | LC_ALL=C sort
}

ai_repo_load() {
  local id="$1" file
  file="$(ai_repo_file "$id")"
  ID="" KIND="" DEFAULT="disabled" RISK_LEVEL="medium" DESCRIPTION="" WHY="" RISK="" SOURCE=""
  URI="" SUITE="" COMPONENTS="" SIGNED_BY="" KEY_FINGERPRINT="" URL="" SHA1="" SDK_ROOT="" IMAGE=""
  # shellcheck disable=SC1090
  . "$file"
  [[ "$ID" == "$id" ]] || ai_die "repository id mismatch in $file"
}

ai_repo_state_file() { printf '%s/%s.state\n' "$AI_REPO_STATE_DIR" "$1"; }

ai_repo_state() {
  local sf
  sf="$(ai_repo_state_file "$1")"
  if [[ -r "$sf" ]]; then tr -d '[:space:]' < "$sf"; else printf '%s\n' "${DEFAULT:-disabled}"; fi
}

ai_repo_write_state() {
  mkdir -p "$AI_REPO_STATE_DIR"
  printf '%s\n' "$2" > "$(ai_repo_state_file "$1")"
}

ai_repo_apt_file() { printf '%s/ai-repo-%s.sources\n' "$AI_REPO_APT_DIR" "$1"; }

ai_repo_usage() {
  cat <<'USAGE'
Usage: ai-repo <command> [id] [--yes]
Commands:
  list                 List repositories, effective states, risk and descriptions
  show <id>            Show source, trust root, risks and state of one repository
  status [id]          Same as list, or show <id>
  enable <id> [--yes]  Enable repository (high/medium risk requires confirmation)
  disable <id>         Disable repository (installed packages/files are not removed)
USAGE
}
