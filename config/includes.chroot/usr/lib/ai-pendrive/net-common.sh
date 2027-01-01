#!/bin/bash
# Note: This code is purely AI-generated.
# Shared egress profile validation and state helpers.

ai_net_state_file() { printf '%s' "${AI_STATE_DIR:-/run/ai-pendrive}/egress.env"; }

ai_net_save_state() {
  local file; file="$(ai_net_state_file)"
  mkdir -p "$(dirname "$file")"
  printf 'EGRESS=%s\nVPN_PROVIDER=%s\n' "$1" "${2:-}" > "$file"
}

ai_net_clear_state() {
  rm -f -- "$(ai_net_state_file)"
}

ai_net_valid_provider() {
  [[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*$ && ${#1} -le 24 ]]
}

ai_net_vpn_iface() {
  local name="ai-${1//[^A-Za-z0-9]/_}"
  printf '%s' "${name:0:15}"
}

ai_net_wg_config() {
  printf '%s/ai-%s.conf' "${AI_NET_WG_DIR:-/etc/wireguard}" "$1"
}

ai_net_validate_wg() {
  local cfg="$1"
  [[ -r "$cfg" ]] || return 1
  grep -q '^\[Interface\]' "$cfg" || return 1
  grep -q '^PrivateKey[[:space:]]*=' "$cfg" || return 1
  grep -q '^\[Peer\]' "$cfg" || return 1
  grep -q '^PublicKey[[:space:]]*=' "$cfg" || return 1
  grep -q '^Endpoint[[:space:]]*=' "$cfg" || return 1
  grep -q '^AllowedIPs[[:space:]]*=' "$cfg" || return 1
}

ai_net_dryrun() {
  [[ "${AI_NET_DRY_RUN:-0}" == "1" ]]
}

ai_net_exec_or_print() {
  if ai_net_dryrun; then
    printf 'DRY-RUN:'; printf ' %q' "$@"; printf '\n'
    return 0
  fi
  exec "$@"
}
