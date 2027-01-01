#!/bin/bash
# Note: This code is purely AI-generated.
# Offline Phase 3 tests: DNS policy, egress profile validation, leak checks, VPN config.

set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
export HOME="$TMP/home" XDG_RUNTIME_DIR="$TMP/run" AI_STATE_DIR="$TMP/state"
export AI_ETC_DIR="$TMP/etc" AI_NET_SYS_PREFIX="$TMP/proc/sys" AI_NET_WG_DIR="$TMP/wireguard"
export AI_DNS_CONF_DIR="$TMP/dns-conf" AI_DNS_NO_RESTART=1
mkdir -p "$HOME" "$XDG_RUNTIME_DIR" "$AI_STATE_DIR" "$AI_ETC_DIR" \
  "$TMP/bin" "$TMP/proc/sys/net/ipv6/conf/all" "$TMP/proc/sys/net/ipv6/conf/default"
chmod 700 "$XDG_RUNTIME_DIR"
BIN="$ROOT/config/includes.chroot/usr/local/bin"
export AI_PENDRIVE_COMMON="$ROOT/config/includes.chroot/usr/lib/ai-pendrive/common.sh"
export PATH="$TMP/bin:$BIN:$PATH"
fail() { printf 'TEST FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'TEST OK: %s\n' "$*"; }

for c in wg-quick systemctl sudo torsocks ip; do
  cat > "$TMP/bin/$c" <<EOF
#!/bin/bash
printf '%s %s\\n' "$c" "\$*" >> "$TMP/cmd.log"
exit 0
EOF
  chmod +x "$TMP/bin/$c"
done
cat > "$TMP/bin/resolvectl" <<'EOF'
#!/bin/bash
echo "resolved ok"
exit 0
EOF
chmod +x "$TMP/bin/resolvectl"

out="$(ai-dns list)"
grep -qx quad9 <<< "$out" || fail "dns list missing quad9"
ai-dns print cloudflare | grep -q '^DNS=1.1.1.1#cloudflare-dns.com' || fail "dns cloudflare"
ai-dns print custom >/dev/null 2>&1 && fail "custom without address accepted" || true
ai-dns print isp >/dev/null 2>&1 && fail "isp without explicit address accepted" || true
ai-dns set quad9 >/dev/null
grep -q '^DNS=9.9.9.9#dns.quad9.net' "$AI_DNS_CONF_DIR/90-ai-dns.conf" || fail "quad9 config missing"
grep -q '^FallbackDNS=$' "$AI_DNS_CONF_DIR/90-ai-dns.conf" || fail "fallback DNS not blank"
grep -q '^DNSOverTLS=yes$' "$AI_DNS_CONF_DIR/90-ai-dns.conf" || fail "DoT not enabled"
ai-dns set isp 192.0.2.53 >/dev/null
grep -q '^DNSOverTLS=no$' "$AI_DNS_CONF_DIR/90-ai-dns.conf" || fail "ISP explicit TLS should be no"
grep -q '^explicit=1$' "$AI_ETC_DIR/dns.env" || fail "explicit DNS marker missing"
ai-dns test >/dev/null || fail "ai-dns test"
pass "ai-dns providers, DoT, explicit ISP/custom, fail-closed"

ai-net list-profiles | grep -qx 'vpn:<provider>' || fail "ai-net profiles"
ai-net up direct -- sh -c 'printf DIRECT_OK' >/dev/null
grep -q '^EGRESS=direct$' "$AI_STATE_DIR/egress.env" || fail "direct state missing"
out="$(AI_NET_DRY_RUN=1 ai-net up airgap -- printf AIRGAP_OK)"
grep -q 'DRY-RUN: unshare -n -- printf AIRGAP_OK' <<< "$out" || fail "airgap dry-run: $out"
out="$(AI_NET_DRY_RUN=1 ai-net up tor -- printf TOR_OK)"
grep -q 'DRY-RUN: torsocks printf TOR_OK' <<< "$out" || fail "tor dry-run: $out"
cat > "$TMP/proton.conf" <<'EOF'
[Interface]
PrivateKey = test-private-key-placeholder
Address = 10.2.0.2/32

[Peer]
PublicKey = test-public-key-placeholder
Endpoint = 203.0.113.10:51820
AllowedIPs = 0.0.0.0/0
EOF
printf 'bad config\n' > "$TMP/bad.conf"
ai-net import-vpn proton "$TMP/bad.conf" >/dev/null 2>&1 && fail "invalid WG config accepted" || true
ai-net import-vpn proton "$TMP/proton.conf" >/dev/null
[[ -f "$AI_NET_WG_DIR/ai-proton.conf" ]] || fail "WG config not imported"
out="$(AI_NET_DRY_RUN=1 ai-net up vpn:proton -- printf VPN_OK)"
grep -q 'DRY-RUN: wg-quick up' <<< "$out" || fail "vpn dry-run missing wg-quick: $out"
out="$(AI_NET_DRY_RUN=1 ai-net up tor+vpn:proton -- printf TV_OK)"
grep -q 'DRY-RUN: wg-quick up' <<< "$out" || fail "tor+vpn dry-run missing wg-init: $out"
grep -q 'DRY-RUN: torsocks printf TV_OK' <<< "$out" || fail "tor+vpn dry-run missing tor"
ai-net up vpn+tor:proton -- true >/dev/null 2>&1 && fail "UDP VPN+Tor accepted" || true
out="$(AI_NET_DRY_RUN=1 AI_NET_TCP_TRANSPORT=1 ai-net up vpn+tor:proton -- printf VT_OK)"
grep -q 'DRY-RUN: torsocks printf VT_OK' <<< "$out" || fail "TCP VPN+Tor dry-run missing tor"
cp "$TMP/proton.conf" "$AI_NET_WG_DIR/ai-warp.conf"
out="$(AI_NET_DRY_RUN=1 ai-net up warp -- printf WARP_OK)"
grep -q 'DRY-RUN: wg-quick up' <<< "$out" || fail "warp dry-run missing wg-quick"
rm -f "$AI_NET_WG_DIR/ai-missing.conf"
ai-net up vpn:missing -- true >/dev/null 2>&1 && fail "missing VPN config accepted" || true
pass "ai-net profiles, WG validation, chains, fail-closed"

printf '1\n' > "$TMP/proc/sys/net/ipv6/conf/all/disable_ipv6"
printf '1\n' > "$TMP/proc/sys/net/ipv6/conf/default/disable_ipv6"
printf 'AI_IPV6="0"\nAI_MODE="ephemeral"\n' > "$AI_STATE_DIR/boot.env"
printf 'profile=quad9\nservers=9.9.9.9#dns.quad9.net\nexplicit=1\n' > "$AI_ETC_DIR/dns.env"
printf 'EGRESS=direct\nVPN_PROVIDER=\n' > "$AI_STATE_DIR/egress.env"
ai-net test-leak | grep -q 'LEAK CHECK OK' || fail "baseline leak check failed"
printf '0\n' > "$TMP/proc/sys/net/ipv6/conf/all/disable_ipv6"
ai-net test-leak >/dev/null 2>&1 && fail "IPv6 leak accepted" || true
printf '1\n' > "$TMP/proc/sys/net/ipv6/conf/all/disable_ipv6"
cat > "$TMP/bin/ip" <<'EOF'
#!/bin/bash
if [[ "$1" == route ]]; then echo "default via 192.0.2.1 dev eth0"; exit 0; fi
exit 0
EOF
chmod +x "$TMP/bin/ip"
printf 'EGRESS=airgap\nVPN_PROVIDER=\n' > "$AI_STATE_DIR/egress.env"
ai-net test-leak >/dev/null 2>&1 && fail "airgap default-route leak accepted" || true
pass "ai-net leak checks fail closed on IPv6/airgap route leaks"

printf 'All Phase 3 helper tests passed\n'
