#!/bin/bash
# Note: This code is purely AI-generated.
# Egress profile lifecycle helpers for ai-net (Tor, WireGuard, chains).

TOR_STARTED=0
VPN_STARTED=""

cleanup_net() {
  if ai_net_dryrun; then return 0; fi
  if [[ "$TOR_STARTED" -eq 1 ]] && ai_have systemctl; then
    sudo systemctl stop tor.service >/dev/null 2>&1 || true
  fi
  if [[ -n "$VPN_STARTED" ]]; then
    sudo wg-quick down "$VPN_STARTED" >/dev/null 2>&1 || true
  fi
}

run_tor() {
  ai_have torsocks || ai_have proxychains4 || ai_die "Tor wrapper (torsocks/proxychains4) missing"
  if ! ai_net_dryrun; then
    if ai_have systemctl && ! systemctl is-active --quiet tor.service 2>/dev/null; then
      ai_have tor || ai_die "tor package is not installed"
      sudo systemctl start tor.service
      TOR_STARTED=1
    fi
  fi
  if ai_have torsocks; then
    ai_net_exec_or_print torsocks "$@"
  else
    if ai_net_dryrun; then
      echo "DRY-RUN: proxychains4 $*"
      return
    fi
    exec proxychains4 -q "$@"
  fi
}

start_vpn() {
  local provider="$1" cfg iface
  ai_net_valid_provider "$provider" || ai_die "invalid provider: $provider"
  cfg="$(ai_net_wg_config "$provider")"
  iface="$(ai_net_vpn_iface "$provider")"
  ai_net_validate_wg "$cfg" || ai_die "missing/invalid WireGuard config for provider $provider ($cfg)"
  ai_have wg-quick || ai_die "wg-quick is not installed"
  if ai_net_dryrun; then
    echo "DRY-RUN: wg-quick up $iface"
    VPN_STARTED="$iface"
    return 0
  fi
  if ! sudo wg-quick show "$iface" >/dev/null 2>&1; then
    sudo wg-quick up "$iface"
  fi
  VPN_STARTED="$iface"
}

run_vpn_command() {
  local provider="$1"; shift
  start_vpn "$provider"
  if [[ $# -gt 0 ]]; then ai_net_exec_or_print "$@"; fi
}

run_profile() {
  local profile="$1"; shift
  case "$profile" in
    direct|airgap|tor)
      ai_net_save_state "$profile"
      if [[ "$profile" == airgap ]]; then
        ai_have unshare || ai_die "unshare is required for airgap profile"
        (($# == 0)) || ai_net_exec_or_print unshare -n -- "$@"
      elif [[ "$profile" == tor ]]; then
        (($# == 0)) || run_tor "$@"
      else
        (($# == 0)) || ai_net_exec_or_print "$@"
      fi
      ;;
    warp)
      ai_net_save_state vpn:warp warp
      (($# == 0)) || run_vpn_command warp "$@"
      ;;
    vpn:*)
      local provider="${profile#vpn:}"
      ai_net_save_state "vpn:$provider" "$provider"
      (($# == 0)) || run_vpn_command "$provider" "$@"
      ;;
    tor+vpn:*)
      local provider="${profile#tor+vpn:}"
      ai_net_save_state "tor+vpn:$provider" "$provider"
      start_vpn "$provider"
      (($# == 0)) || run_tor "$@"
      ;;
    vpn+tor:*)
      local provider="${profile#vpn+tor:}"
      [[ "${AI_NET_TCP_TRANSPORT:-0}" == "1" ]] || ai_die \
        "vpn+tor requires a TCP-capable VPN transport; WireGuard/UDP is unsupported (fail closed)"
      ai_net_save_state "vpn+tor:$provider" "$provider"
      start_vpn "$provider"
      (($# == 0)) || run_tor "$@"
      ;;
    *) ai_die "unknown egress profile: $profile" ;;
  esac
}
