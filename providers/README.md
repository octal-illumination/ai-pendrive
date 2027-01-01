[Note: All documentation and code in this project are purely AI-generated.]

# Egress provider profiles

Runtime egress is managed by `ai-net`; no provider starts at boot and no
profile falls back to ISP/DHCP DNS. Configure providers explicitly as the user.

- `direct` — explicit host network, still uses the configured project DNS policy.
- `airgap` — `unshare -n` namespace with no network route (fail closed).
- `tor` — requires `tor` and `torsocks`/`proxychains4`; DNS and TCP use Tor,
  UDP apps fail closed through the wrapper. `tor.service` is disabled at boot
  and started only on user action.
- `vpn:<provider>` — validated WireGuard config imported via
  `ai-net import-vpn <provider> <file>` into `/etc/wireguard/ai-<provider>.conf`;
  requires `wg-quick`. Proton, Riseup, WARP, and other providers use this
  generic config path; missing/invalid configs fail closed.
- `warp` — alias for `vpn:warp`; use `wgcf`/official WARP generated WireGuard
  config imported as provider `warp` (no automatic key generation or traffic).
- `tor+vpn:<provider>` — bring up the validated VPN first, then run the app
  through the Tor wrapper.
- `vpn+tor:<provider>` — requires `AI_NET_TCP_TRANSPORT=1` and a TCP-capable
  transport; WireGuard/UDP is rejected fail closed.
- `ai-tailscale` — manual-only helper. Tailscale is not in Debian main; install
  from the official Tailscale package/source if needed, then start it with
  `ai-tailscale up`; `tailscaled.service` is disabled at boot by the image hook.

`ai-net test-dns` and `ai-net test-leak` enforce DNS policy, IPv6 default-deny,
and airgap/route checks. QEMU/cloud gates cover offline behavior; physical
pen-drive and manual hardware verification are intentionally separate.
