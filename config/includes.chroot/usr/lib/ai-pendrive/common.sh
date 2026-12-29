#!/bin/bash
# Note: This code is purely AI-generated.
# Shared helpers for ai-pendrive runtime commands.

AI_STATE_DIR="${AI_STATE_DIR:-/run/ai-pendrive}"
AI_ETC_DIR="${AI_ETC_DIR:-/etc/ai-pendrive}"
AI_STATE_FILE="$AI_STATE_DIR/boot.env"

ai_log() { printf '[ai-pendrive] %s\n' "$*" >&2; }
ai_die() { printf '[ai-pendrive] ERROR: %s\n' "$*" >&2; exit 1; }

ai_need_root() {
  if [[ "$(id -u)" -ne 0 ]]; then
    ai_die "this action requires root (use sudo or pkexec)"
  fi
}

ai_load_state() {
  # shellcheck disable=SC2034
  AI_MODE="ephemeral"
  # shellcheck disable=SC2034
  AI_IPV6="0"
  # shellcheck disable=SC2034
  AI_MAC="random"
  AI_SECURE_BOOT="unknown"
  AI_ROOT_INTEGRITY="unknown"
  if [[ -r "$AI_STATE_FILE" ]]; then
    # shellcheck disable=SC1090
    . "$AI_STATE_FILE"
  fi
}

ai_have() { command -v "$1" >/dev/null 2>&1; }

ai_assurance_state() {
  if [[ "${AI_SECURE_BOOT:-unknown}" == "enabled" &&
        "${AI_ROOT_INTEGRITY:-unknown}" == "signed-verity" ]]; then
    printf 'full'
  else
    printf 'reduced'
  fi
}

ai_prompt() {
  local prompt="$1" value
  if [[ -t 0 ]]; then
    read -rsp "$prompt: " value
    printf '\n' >&2
  else
    IFS= read -r value || true
  fi
  printf '%s' "$value"
}
