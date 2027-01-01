#!/bin/bash
# Note: This code is purely AI-generated.
# Shared control-center action dispatcher with GUI/TUI/CLI parity.

ai_control_actions() {
  cat <<'ACTIONS'
status
browser
browser-tor
dns-status
dns-list
dns-set
net-status
net-profiles
net-up
vault-status
vault-unlock
vault-lock
persistence-status
persistence-unlock
persistence-lock
mount-list
mount
unmount
storage-status
storage-check
storage-prune
stick-status
stick-install-usb
chooser-open
chooser-list
wallpaper-cycle
wallpaper-random
wallpaper-set
wallpaper-auto
window-mode
repos-list
share-status
share-kdeconnect
share-bluetooth
share-mtp
remote-status
vm-status
vm-list
vm-start
vm-stop
vm-manager
compat-status
agent-status
agent-env
tailscale-status
tailscale-up
tailscale-down
boot-minimal
ACTIONS
}

ai_control_action() {
  local action="${1:-status}"; shift || true
  case "$action" in
    status)
      ai-tray --status 2>/dev/null || true
      ai-net status 2>/dev/null | head -6 || true
      ai-dns status 2>/dev/null | head -6 || true
      ai-storage status 2>/dev/null | head -8 || true
      ;;
    browser) ai-browser --egress "${1:-direct}" ;;
    browser-tor) ai-browser --egress tor --browser tor-browser ;;
    dns-status) ai-dns status ;;
    dns-list) ai-dns list ;;
    dns-set) ai-dns set "$@" ;;
    net-status) ai-net status ;;
    net-profiles) ai-net list-profiles ;;
    net-up) ai-net up "$@" ;;
    vault-status) ai-vault status ;;
    vault-unlock)
      if [[ -n "${AI_VAULT_PASSPHRASE:-}" ]]; then ai-vault unlock; else
        pass="$(ai_prompt "Vault passphrase")"; AI_VAULT_PASSPHRASE="$pass" ai-vault unlock; unset pass
      fi
      ;;
    vault-lock) ai-vault lock ;;
    persistence-status) ai-persistence status ;;
    persistence-unlock)
      pass="$(ai_prompt "Persistence passphrase")"
      if [[ "$(id -u)" -eq 0 ]]; then printf '%s' "$pass" | ai-persistence unlock; else
        printf '%s' "$pass" | sudo ai-persistence unlock; fi
      unset pass
      ;;
    persistence-lock) sudo ai-persistence lock ;;
    mount-list) ai-mount list ;;
    mount) ai-mount mount "$@" ;;
    unmount) ai-mount unmount "$@" ;;
    storage-status) ai-storage status ;;
    storage-check) ai-storage check ;;
    storage-prune) ai-storage prune ;;
    stick-status) ai-stick status ;;
    stick-install-usb) ai-stick install-usb ;;
    chooser-open) ai-chooser open ;;
    chooser-list) ai-chooser list ;;
    wallpaper-cycle) ai-wallpaper cycle ;;
    wallpaper-random) ai-wallpaper random ;;
    wallpaper-set) ai-wallpaper set "$@" ;;
    wallpaper-auto) ai-wallpaper auto "$@" ;;
    window-mode) ai-window-mode "${1:-status}" "${2:-}" ;;
    repos-list) ai-repo list ;;
    share-status) ai-share status ;;
    share-kdeconnect) ai-share kdeconnect ;;
    share-bluetooth) ai-share bluetooth ;;
    share-mtp) ai-share mtp "${1:-}" ;;
    remote-status) ai-remote status ;;
    vm-status) ai-vm check ;;
    vm-list) ai-vm list ;;
    vm-start) ai-vm start ;;
    vm-stop) ai-vm stop ;;
    vm-manager) ai-vm manager ;;
    compat-status) ai-compat status ;;
    agent-status) ai-agent status ;;
    agent-env) ai-agent env ;;
    tailscale-status) ai-tailscale status ;;
    tailscale-up) ai-tailscale up ;;
    tailscale-down) ai-tailscale down ;;
    boot-minimal) ai-boot-minimal check ;;
    *) ai_die "unknown action: $action" ;;
  esac
}
