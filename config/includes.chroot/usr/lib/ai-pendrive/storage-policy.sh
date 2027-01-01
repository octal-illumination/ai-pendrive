#!/bin/bash
# Note: This code is purely AI-generated.
# Shared universal storage path policy for desktop, terminal, apps, and agents.

ai_data_root() {
  printf '%s' "${AI_DATA_ROOT:-$HOME/AI-Data}"
}

ai_storage_paths() {
  local root; root="$(ai_data_root)"
  printf 'data_root=%s\n' "$root"
  local sub
  for sub in Documents Downloads Projects Media Models Scratch; do
    printf '%s=%s/%s\n' "$(echo "$sub" | tr '[:upper:]' '[:lower:]')" "$root" "$sub"
  done
}

ai_ensure_storage_paths() {
  local root; root="$(ai_data_root)"
  mkdir -p "$root"/{Documents,Downloads,Projects,Media,Models,Scratch}
  chmod 700 "$root" 2>/dev/null || true
}

ai_mounted_source() {
  findmnt -nr -o TARGET --source "$1" 2>/dev/null || true
}

ai_is_mountpoint() {
  local path="$1"
  [[ -d "$path" ]] || return 1
  [[ "$(findmnt -nr -o TARGET --mountpoint "$path" 2>/dev/null || true)" == "$path" ]]
}
