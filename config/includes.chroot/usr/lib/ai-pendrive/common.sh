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

# Verify a base64url RSA/SHA-256 signature over one kernel-arg token using the
# project boot signing certificate (never the private key).
ai_verify_signed_token() {
  local token="$1" sig_b64="$2" cert="${AI_BOOT_CERT:-$AI_ETC_DIR/boot-signing-cert.pem}"
  [[ -n "$sig_b64" && -r "$cert" ]] || return 1
  ai_have openssl || return 1
  local padded tmp pubkey rc
  padded="$sig_b64"
  case $(( ${#sig_b64} % 4 )) in
    0) ;;
    2) padded="${sig_b64}==" ;;
    3) padded="${sig_b64}=" ;;
    *) return 1 ;;
  esac
  tmp="$(mktemp "${TMPDIR:-/tmp}/ai-sig.XXXXXX")" || return 1
  pubkey="$(mktemp "${TMPDIR:-/tmp}/ai-pub.XXXXXX")" || { rm -f -- "$tmp"; return 1; }
  if ! printf '%s' "$padded" | tr '_-' '/+' | base64 -d > "$tmp" 2>/dev/null || [[ ! -s "$tmp" ]]; then
    rm -f -- "$tmp" "$pubkey"
    return 1
  fi
  # dgst -verify needs a public-key file; extract it from the X.509 certificate.
  if ! openssl x509 -in "$cert" -pubkey -noout > "$pubkey" 2>/dev/null || [[ ! -s "$pubkey" ]]; then
    rm -f -- "$tmp" "$pubkey"
    return 1
  fi
  printf '%s' "$token" | openssl dgst -sha256 -verify "$pubkey" -signature "$tmp" >/dev/null 2>&1
  rc=$?
  rm -f -- "$tmp" "$pubkey"
  return "$rc"
}
