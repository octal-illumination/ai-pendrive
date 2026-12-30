<!-- HTML sibling: regenerate ONLY via the workspace docs generator script — Rule 18c left-aligned CSS. Never hand-roll pandoc. -->
# Portable AI Workstation USB — Architecture

> **Note:** All documentation and code in this project are purely AI-generated.

**Status:** Architecture baseline approved and expanded with GUI/context-menu control, DNS privacy policy, VPN-over-Tor, cross-device sharing, VM/compatibility support, window modes, wallpaper control, application chooser, and expanded application/tool catalog. Core project documents, directory scaffold, Phase 1 build/signing/persistence helpers, runtime `ai-*` helper sources, and non-core virtualization/build/Android package layers exist; end-to-end signed boot, provider hardening, GUI/tray parity, and hardware validation remain pending.

---

## 1. Purpose, Principles and Scope

This project builds a bootable, portable Linux workstation on a USB pendrive
for AI-assisted development, Android ROM/app work, privacy-sensitive networking,
and arbitrary user-directed computing.

### 1.1 Non-negotiable principles

- **Freedom first.** The system does not enforce laws, provider terms, content
  policies, P2P rules, destination rules, or how many tunnels the user opens.
  Those are the user's responsibility. Providers may enforce their own limits
  in their infrastructure; the workstation does not pre-emptively enforce them.
- **Privacy.** No telemetry, no phone-home, no mandatory accounts, no
  background AI activity, no logging of secret values, no hidden traffic.
- **Security by design.** Encrypted persistence, signed boot chain, verified
  read-only root, vault-only secrets, fail-closed network namespaces.
- **User consent is architectural.** Destructive actions, extra storage mounts,
  vault unlocks, and network egress are explicit user choices.
- **Minimal running system.** Install what is needed, but start only essential
  services at boot. Optional services (Tailscale, Tor, VPN namespaces, rclone,
  containers, AI harnesses) are started on demand or explicitly enabled once
  by the user and persisted.
- **Uniformity.** All AI harnesses share one rules, provider, model, key-scope,
  and egress configuration layer. Pi and OpenCode are the only bundled
  harnesses for now; more can be installed later from inside the booted drive.
- **GUI-first, TUI fallback.** Every operation is available through GUI windows,
  tray menus, and right-click context menus; TUI/CLI commands remain a complete
  fallback and automation interface.
- **DNS privacy by default.** The system never uses ISP/DHCP-provided DNS
  automatically under any profile; the default resolver is Quad9 DoH/DoT and
  every resolver choice is configurable through UI and text config.
- **User-controlled visible storage.** Unmounted storage devices are visible in
  the file manager; a user click mounts read-write and a right-click menu offers
  read-only mount. Nothing auto-mounts on boot, login, or hotplug.
- **Effortless interoperability.** Files, images, and media can be shared over
  Bluetooth, Wi-Fi/LAN, and USB with Android, iPhone, and other devices through
  integrated GUI/context-menu actions.
- **Portable virtual lab.** Windows, Linux, Android, and Hackintosh VMs can run
  from internal, external, or pendrive storage when space is available, plus
  Wine/Proton compatibility for Windows apps.

---

## 2. High-Level Architecture

```text
┌────────────────────────────────────────────────────────────────────────┐
│ SIGNED READ-ONLY LIVE MEDIA (SquashFS, dm-verity, Secure Boot chain)   │
│ Debian 13 base + signed shim/GRUB/UKIs + kernel/initrd + base system   │
│ + shell (fish default, bash fallback) + desktop options + browsers     │
│ + Pi/OpenCode + network/vault/storage helpers + dev toolchains         │
└────────────────────────────────────────────────────────────────────────┘
                                  │
┌────────────────────────────────────────────────────────────────────────┐
│ LUKS2 (authenticated integrity) → Btrfs persistence                    │
│ profile · vault · apps · tools · tasks · models · system-overlay       │
│ Universal mount paths; no auto-mount of additional storage             │
└────────────────────────────────────────────────────────────────────────┘
                                  │
                    ┌─────────────┴──────────────┐
                    │      ESSENTIAL SERVICES    │
                    │ systemd / journald         │
                    │ NetworkManager             │
                    │ display manager + desktop  │
                    │ egressd (on demand)        │
                    │ vaultd (socket activated)  │
                    │ ai-tray (desktop session)  │
                    └─────────────┬──────────────┘
                                  │
        ┌─────────────────────────┴────────────────────────────┐
        │ ai-run / ai-net / ai-vault / ai-app / ai-remote      │
        │ Uniform launcher for agents, browsers, apps, tools   │
        └─────────────────────────┬────────────────────────────┘
                                  │
┌────────────────────────────────────────────────────────────────────────┐
│ EGRESS FABRIC                                                           │
│ host direct netns · airgap netns · Proton WireGuard netns ·             │
│ RiseupVPN netns · Cloudflare WARP netns · Tor core + app netns          │
│ Tor-over-VPN layering · fail-closed kill switch · explicit boot IPv6    │
└────────────────────────────────────────────────────────────────────────┘
```

### 2.1 Core CLI and components

| Component | Responsibility |
|---|---|
| `egressd` | Root helper that creates/destroys namespaces, WireGuard/OpenVPN/Tor paths, nftables rules, DNS binds, and fail-closed routing |
| `ai-net` | User CLI: egress status, provider config import, namespace launch helpers |
| `ai-dns` | DNS profile manager: per-profile resolver selection, leak tests, explicit ISP-DNS override UI |
| `ai-control` / `ai-tray` | GUI control center and StatusNotifierItem/AppIndicator tray plus Waybar/panel JSON and XDG menus/context actions |
| `ai-run` | Universal launcher combining egress profile, vault key scope, env, and app/agent profile |
| `ai-vault` / `vaultd` | Encrypted secret vault, on-demand materialization, auto-lock |
| `ai-browser` | Brave/Chrome/Chromium/Tor Browser launcher enforcing one `--user-data-dir` per egress |
| `ai-app` | Install/remove/rollback apps in persistent `@apps`, session tmpfs, or `@system-overlay` |
| `ai-chooser` | Application/category/wallpaper chooser generator and apply helper (HTML + CSV/XLSX) |
| `ai-wallpaper` | Shared wallpaper picker/cycler for all desktops/WMs (manual/auto/random, hotkeys/context menu) |
| `ai-share` | Unified file/image sharing over Bluetooth, Wi-Fi/LAN, and USB with device detection |
| `ai-mount` | Storage visibility and user-initiated mount helper (RW click, RO right-click, never auto) |
| `ai-vm` | VM manager for Windows/Linux/Android/Hackintosh guests on internal/external/pendrive storage |
| `ai-compat` | Wine/Proton/Bottles/Lutris prefix and launcher manager for Windows apps |
| `ai-rdp` | Remote-desktop launcher (Remmina/FreeRDP, RustDesk, VNC) with no auto-start |
| `ai-remote` | rclone, restic, borg, sshfs workflows; on-demand mounts only |
| `ai-stick` | Update, verify, backup, snapshot, wipe/factory-reset helpers |
| `ai-agent` | Uniform AI harness adapter for Pi, OpenCode, and later installed harnesses |

---

## 3. Boot, Media Integrity and Signing

### 3.1 Partitioning

| Partition | Format | Purpose |
|---|---|---|
| 1 | ISO9660 + FAT32 EFI/boot | shim/GRUB, per-profile UKIs, kernel, initrd, SquashFS + dm-verity sidecars, manifests |
| 2 | LUKS2 (authenticated integrity) → Btrfs | encrypted persistence occupying the remainder of the drive |

`scripts/build/partition-usb.sh` adds GPT partition 2 after the ISO hybrid
partition, moves the backup GPT to the end of the device, sets type `8309`,
refuses existing partition 2/mounted targets, and calls `make-persistence.sh`.
`scripts/write-usb.sh --with-persistence rest|8G` invokes it after the verified
ISO write (same explicit destructive confirmation).

### 3.2 Secure build environment

- Build in an isolated offline/controlled build VM or container with pinned
  Debian snapshot repositories and reproducible live-build inputs. The
  container and snapshot pin live in `build-env/`; `scripts/build/run-in-build-env.sh`
  runs local and hosted builds through the same image, and `build-rootfs.sh`
  passes the pinned snapshot mirrors to `lb config`.
- Produce an SBOM, package manifest, image digest manifest, and detached
  signatures for release artifacts.
- Signing keys live only in the secure build environment; private signing keys
  are never placed on the pendrive or in the repository.
- Users can build, verify, and update the image with documented scripts.

### 3.3 Boot chain and tamper protection

- **Secure Boot enabled:** shim → signed GRUB/signed UKI → signed kernel and
  initrd → dm-verity verified read-only SquashFS root. User enrolls the project
  MOK/public certificate once. A modified bootloader, kernel, initrd, root
  image, or verified boot option fails signature/verity verification and is
  refused.
- **Non-Secure Boot:** the image still boots. dm-verity and software signature
  checks still run, but firmware does not enforce the boot chain; the system
  reports this state clearly in `ai-tray`/`ai-stick status`.
- **Persistence integrity:** LUKS2 encrypted Btrfs uses authenticated integrity
  (dm-integrity or equivalent) so offline modification of encrypted data is
  detected/refused rather than silently accepted.
- **Build helpers:** `scripts/build/make-verity.sh` produces the live-boot
  sidecars (`filesystem.squashfs.verity`, bare-hex `.roothash`, optional PKCS#7
  `.roothash.p7s`); `scripts/build/make-uki.sh` builds a UEFI Unified Kernel
  Image from the Debian kernel, initrd, and embedded command line using the
  systemd stub (`ukify` + `systemd-boot-efi`); `sign-boot.sh` signs PE/COFF
  boot artifacts with the project MOK key and emits `boot-signatures.json`;
  `make-persistence.sh` formats an explicit partition or image as LUKS2
  authenticated integrity + Btrfs (`@`, `@home`, `@state`, `@snapshots`) and
  refuses unconfirmed/ambiguous targets. `assemble-iso.sh` requires the staged
  shim (`bootx64.efi`) and GRUB (`grubx64.efi`/`gcdx64.efi`) chain, runs
  `make-verity.sh`, builds per-mode/override UKIs, and injects GRUB
  `chainloader` menu entries. Signed local builds sign only the UKIs (leaving
  `/live/vmlinuz` unsigned so Secure Boot cannot bypass the UKI chain), embed
  `dm-verity-root-hash=filesystem.squashfs:<roothash>` plus
  `dm-verity-enforce-roothash-signature` in signed UKI command lines, sign the
  root hash, and copy public MOK enrollment media to `/live/mok/` and the DER
  certificate to `/etc/ai-pendrive/`. Debian's kernel enables
  `CONFIG_DM_VERITY_VERIFY_ROOTHASH_SIG_SECONDARY_KEYRING` and loads MOK/UEFI
  db keys so the enrolled project certificate verifies the PKCS#7 root-hash
  signature. Hosted unsigned builds still produce all UKIs with the verity root
  hash, verity sidecars, and public MOK media, but omit signatures/enforcement.
  Non-UKI fallback entries also receive the root-hash argument and, on signed
  builds, the enforcement flag.
- **Signed override tokens:** when local signing material exists,
  `inject-boot-menu.py` signs each `ai.ipv6=`/`ai.mac=` override token with
  RSA/SHA-256 and appends it as `ai.sig.<name>=<base64url>` to the matching
  GRUB menu entry; `build-rootfs.sh` embeds the public boot signing certificate
  at `/etc/ai-pendrive/boot-signing-cert.pem`, and `config/includes.chroot/usr/lib/ai-pendrive/common.sh` provides
  `ai_verify_signed_token` for runtime verification. Unsigned builds omit the
  signatures, so the runtime rejects all overrides.
- **Limits stated honestly:** Secure Boot + dm-verity + authenticated LUKS
  protect against boot/root/persistence tampering. Malicious firmware,
  hardware implants, or physical DRAM attacks are outside the software threat
  model.

### 3.4 Boot modes and signed override profiles

GRUB/UKI menu offers:

- **Ephemeral** — writes only to RAM; nothing persists.
- **Persistent** — unlock LUKS2 and use persistence subvolumes.
- **Snapshot** — boot from a selected Btrfs snapshot; new changes in a fresh
  snapshot.
- **Rescue/Offline** — minimal shell, no automatic network/egress services.
- **Wipe/Factory** — explicit destructive confirmation required.

For each mode, boot options are selectable from the signed boot menu:

| Option | Default | Override |
|---|---|---|
| IPv6 | **Denied system-wide in all modes** | "Enable IPv6" signed boot profile / non-Secure-Boot kernel arg `ai.ipv6=1` |
| MAC address | **Random MAC per boot/activation** | "Permanent MAC" or "Stable MAC" signed boot profile / kernel arg `ai.mac=permanent` / `stable` / `random` |

- With Secure Boot, overrides are pre-built signed UKI/GRUB option profiles so
  arbitrary unsigned kernel-command-line editing cannot weaken the chain.
- With Secure Boot disabled, the same options remain available plus free-form
  kernel command line for advanced users.
- IPv6 disable applies in all boot modes; the override lifts it globally for
  that boot in all modes. Egress profiles that cannot carry IPv6 (for example
  IPv4-only VPN endpoints) continue to fail closed rather than leak IPv6.
- MAC randomization applies to Wi-Fi and Ethernet interfaces by default through
  NetworkManager; permanent/stable MAC is an explicit user override.
- Overrides are per-boot unless the user explicitly saves a persistent override
  in their encrypted profile.

**Current helper implementation:** `inject-boot-menu.py` (using
`boot_profiles.py`) builds eight per-profile UKIs under `/EFI/Linux/` —
Ephemeral (default), Persistent, Snapshot, Rescue, Wipe, IPv6, Stable MAC, and
Permanent MAC — and inserts GRUB `chainloader` entries for them. Override
tokens are RSA/SHA-256 signed as `ai.sig.<name>=` inside signed UKI command
lines when build signing keys are present, and written to
`/live/boot-menu.json`. `ai-boot-setup` reads `ai.mode`, `ai.ipv6`, `ai.mac`,
and `ai.sig.*` from `/proc/cmdline`, accepts override values only after
`ai_verify_signed_token` verifies them against the embedded project boot
certificate (unsigned or mismatched overrides are ignored with a warning and
fail closed), detects Secure Boot from EFI variables, records signed dm-verity
intent from the kernel command line, and writes state in
`/run/ai-pendrive/boot.env` plus `/etc/ai-pendrive/boot-mode.env`. It applies
IPv6 sysctls, writes NetworkManager MAC policy, masks NetworkManager/
systemd-resolved/sshd/tailscaled/lightdm at runtime in Rescue mode, and records
a non-destructive Wipe request marker. `ai-tray --status` and `ai-stick status`
report mode, Secure Boot, root integrity, and a reduced-assurance warning when
both are not active. Static defaults ship in `/etc/sysctl.d/90-ai-ipv6.conf`
and `/etc/NetworkManager/conf.d/90-ai-defaults.conf`; persistence unpacking is
handled by `ai-persistence` (explicit format/unlock/lock, boot-state loading so
Snapshot mounts read-only, by-label symlink resolution, and binds for
`@home`/`@state`). Wipe never erases automatically and requires explicit
`--yes-destroy`. Direct QEMU smoke transfers the guest command block as a
base64 script file before any sudo call, avoiding tty-flush races. The shim →
Debian-signed GRUB → project-MOK-signed UKI chain removes grub.cfg command-line
editing from the Secure Boot trust path because `/live/vmlinuz` stays unsigned;
MOK certificate enrollment remains a one-time manual firmware/shim step
(documented in `config/mok/ENROLL.txt`), not an unsupervised agent action.

---

### 3.5 Hosted release pipeline and assembly flow

- **Public repository:** GitHub is public; secrets/private keys are never
  committed or handed to hosted runners. Public MOK certificate and release
  public key live in `config/signing/`.
- **Build jobs:** `build-core.yml` and `build-profiles.yml` build unsigned
  component bundles on separate standard hosted runners (4 vCPU, 16 GB RAM,
  14 GB SSD, 6-hour limit) and upload direct artifacts when <=1.9 GiB or
  `<1.9 GiB` chunks otherwise to draft releases.
- **Assembly job:** `assemble-release.yml` downloads components on a clean
  runner, assembles the ISO, and publishes it direct when it fits within the
  per-asset limit (default 1900 MiB) or splits it into `<1.9 GiB` chunks when
  larger, then uploads the unsigned draft release. Asset selection follows the
  manifest chunk list (`release-asset-paths.sh`), not a `*.part.*` glob. Release
  splits solve GitHub asset limits, not runner disk limits: images too large
  for one runner are assembled locally or on a self-hosted runner with external
  storage.
- **Local signing:** `sign-published-release.sh` downloads only metadata,
  signs `SHA256SUMS` with the local Ed25519 key, uploads `SHA256SUMS.sig`, and
  optionally publishes the draft. Hosted CI never sees private keys.
- **Encrypted mirror:** `sync-gdrive-release.sh` copies signed release assets
  (direct ISO or chunks) and metadata to
  `gdrive-crypt:ai-pendrive/images/<version>/<profile>/` with no
  additional encryption layer (the remote is already encrypted).
- **Streaming verified fetch:** `fetch-path` downloads direct ISO or chunks
  from GitHub or gdrive-crypt directly into one destination ISO, verifying each
  chunk/asset and the final SHA-256 against the signed manifest; only small
  metadata is staged locally. gdrive-crypt has no compute, so assembly happens on a runner or
  local/external-disk host, not inside gdrive.

---

## 4. Storage Architecture

### 4.1 Universal storage model

Persistent storage is one LUKS2/Btrfs pool exposed through clear, stable paths
so desktop, terminal, apps, containers, and AI harnesses all see the same data:

| Path | Subvolume | Purpose |
|---|---|---|
| `/persist` | Btrfs root | Stable entry point to all persistent subvolumes |
| `$HOME` | `@profile` | User home, configs, desktop/browser profiles, documents |
| `/opt/ai/apps` | `@apps` | User/AI-installed apps and wrappers |
| `/opt/ai/tools` | `@tools` | Persistent toolchains, SDKs, AVDs, containers |
| `/var/lib/ai/tasks` | `@tasks` | Task artifacts/snapshots/transcripts |
| `/var/lib/ai/models` | `@models` | Optional local models |
| `/persist/mounts` | `@profile/mounts` | User-created mount points for rclone/sshfs |
| `/mnt/<label>` | user-mounted storage | Additional internal/external drives, models, datasets |

- General persistent data is accessible to all user-run apps/agents under normal
  user permissions; there is no per-harness or per-app hidden storage silo.
- Only secrets remain vault-scoped; storage itself is universal.
- Containers/namespaces receive explicit bind mounts of selected persistent
  directories.
- `@system-overlay` is an optional persistent system layer for system-wide
  packages, with snapshot/rollback; normal installs go to `@apps` or `@tools`.

### 4.2 Additional drives and file-manager visibility

- Any additional internal or external pendrive/hard drive/storage connected to
  the machine can be mounted by the user for models, datasets, build trees, VMs,
  or other content.
- **Nothing is auto-mounted** by the system, desktop, or AI. Device icons appear
  in the file manager and device list as unmounted volumes.
- **Single click / primary action** on an unmounted device performs a
  user-initiated read-write mount (with LUKS passphrase prompt if encrypted).
- **Right-click context menu** offers `Mount read-write`, `Mount read-only`,
  `Unmount`, `Open in file manager`, and `Share via ai-share`.
- Mounted storage is accessible through `/mnt/<label>` and can be selected as
  a model/data/toolchain/VM location for any app, agent, or VM. Standard user
  permissions apply; system-wide mounts require explicit authorization.
- udisks2/GVFS provide device discovery and mount computation; `ai-mount`
  currently implements explicit `list`, `mount <dev> [--ro]`, and
  `unmount <dev>` (never auto-mounts), while file-manager click/right-click
  integration and `ai-stick verify/backup` remain planned.

### 4.3 Vault storage

`@vault` lives inside encrypted persistence but adds a second layer: every
secret is an **age** envelope. Only an authorized task receives materialized
values in `/run/ai-vault` tmpfs (`0700` root/vault helper) or environment
injection. The vault locks on idle or logout and wipes tmpfs material.

---

## 5. Network and Egress Architecture

### 5.1 Defaults

- Host is normal and **direct** by default; no VPN/Tor/Tailscale starts at boot.
- **IPv6 denied by default** system-wide; boot override can enable it for all
  modes as described in Section 3.
- **Random MAC by default** for all network interfaces; boot override available.
- Tor, VPNs, and Tailscale are on-demand services.
- **ISP/DHCP DNS is never used automatically** under any profile. Default DNS
  is Quad9 DoH/DoT; every resolver is explicitly selectable in GUI/text config.
  The only way ISP DNS is used is an explicit per-profile manual selection in
  the UI or text config, with a clear warning label.
- Fail-closed: if a tunnel inside a namespace drops, the namespace ends up with
  no route and no DNS; apps cannot fall back to the host's direct network or
  DHCP/ISP DNS.

### 5.2 Namespace fabric

```text
HOST NETNS (direct, normal network)
  wlan0 / eth0 ── NetworkManager ── normal internet
        │
        ├── airgap: loopback only
        ├── vpn:proton:<config>       WireGuard only, provider DNS only if selected
        ├── vpn:riseup                 official RiseupVPN client/OpenVPN only
        ├── vpn:warp                   WireGuard via wgcf only
        ├── tor-core (direct or inside a VPN namespace)
        │     └── tor-app netns: TCP+DNS to Tor proxy only, UDP/IPv6 blocked
        ├── tor+vpn:<provider>         Tor-over-VPN: app → VPN → Tor
        └── vpn+tor:<provider>         VPN-over-Tor: app → Tor → VPN (TCP only)
```

- Each VPN namespace contains only its tunnel interface as default route;
  physical interfaces are not visible inside.
- WireGuard/OpenVPN provider keys/configs live in `@vault/net/` and are
  materialized root-only into `/run/ai-net/`.
- DNS is per-namespace via bind-mounted resolver config; no DNS leak to host
  or ISP/DHCP resolver.
- **Tor is universal, not only for Pi.** Any app, CLI, browser, agent, git,
  rclone, package tool, or script can run via `ai-run --net tor -- <command>`,
  through Tor's proxy-only namespace; Tor Browser and Brave Tor launches use
  the same fabric.
- **Tor-over-VPN** (`tor+vpn:<provider>`) routes app → VPN namespace → Tor.
  ISP sees the VPN; Tor exit sees the VPN exit.
- **VPN-over-Tor** (`vpn+tor:<provider>`) routes app → Tor → VPN. This requires
  a TCP-capable VPN transport (for example OpenVPN TCP or a reviewed TCP
  proxy/tunnel); WireGuard UDP cannot traverse Tor directly and must fail
  closed rather than bypass Tor. UI labels clearly describe the privacy
  difference; both profiles are supported.
- Tor app namespaces allow TCP and DNS through Tor; UDP fails closed because
  Tor does not carry UDP; no direct fallback exists.

### 5.3 Initial providers

Only these providers are in scope now; the provider adapter layer remains
extensible for future providers:

| Provider | Integration | Notes |
|---|---|---|
| **Proton VPN** | Import manual WireGuard configs into vault; native WireGuard adapter | WireGuard only in system; provider, not the system, enforces plan/server limits |
| **RiseupVPN** | Official Debian `riseup-vpn` package; client-managed adapter in dedicated namespace | Confirmed "Rise = RiseupVPN"; OpenVPN-based; QEMU validation required |
| **Tor** | `tor` + `privoxy` + `torsocks`; direct or inside VPN | Universal egress profile for all apps and all DNS/TCP traffic |
| **Cloudflare WARP** | `wgcf`-generated WireGuard config stored in vault | Encrypted transport; UI labels it as WARP, not an anonymity VPN |

No system-side enforcement of Proton Free plan limits, connection counts,
server restrictions, P2P restrictions, or content policy. If the provider's
infrastructure refuses or limits a connection, that is the provider's action,
not the system's. No other third-party VPN providers are bundled in the initial
build; they can be added later as adapters/apps.

### 5.4 Tailscale

- Tailscale is **installed by default**.
- `tailscaled` and `tailscale up` do **not** start at boot.
- The user enables/starts it after boot when needed; persistent boot enablement
  or saved configuration can be configured once from within the booted drive.
- Tailscale is an overlay tool, not a substitute for egress profiles; the user
  decides how to combine them.

### 5.5 DNS privacy and resolver policy

- **Never automatic ISP/DHCP DNS.** NetworkManager/connection profiles, DHCP
  leases, and IPv6 RDNSS/RA DNS are ignored for resolver selection in all
  profiles. The manager uses only explicit per-profile resolver configuration
  from `/persist/profile/network/dns.yaml` (generated/edited through UI or
  text config).
- **Default:** Quad9 DoH/DoT (privacy-respecting, globally accessible anycast).
- **Selectable resolvers:** Quad9, Cloudflare, Google, Mullvad, NextDNS,
  custom DoH/DoT/plain resolver, and a clearly labelled explicit ISP DNS option
  available only through manual UI/text selection with a warning.
- **VPN profiles:** a VPN provider DNS may be used only when that profile is
  explicitly configured to use it; otherwise the selected privacy resolver is
  used over the VPN tunnel. No silent fallback to host/ISP resolver.
- **Tor profiles:** use Tor's internal name resolution (`socks5h` remote DNS
  for proxy-aware apps; Tor DNSPort / transparent redirect for non-proxy-aware
  apps). Local resolver access and UDP/53 or unapproved TCP/53 are blocked;
  public DNS servers are unreachable inside the Tor namespace.
- **Failure behavior:** if the selected resolver is unavailable, DNS fails
  closed with a visible UI/tray error; it never falls back to DHCP/ISP DNS.
  Leak tests (`ai-net test-leak`, GUI Network Doctor) verify resolver identity,
  route, IPv6, and port-53 behavior.
- **UI parity:** resolver choice, per-profile override, custom resolver entry,
  and leak tests are available through `ai-control`/`ai-dns` GUI and TUI.

---

## 6. AI Runtime and Uniform Configuration

### 6.1 Bundled harnesses

- **Pi** and **OpenCode** only for now.
- Additional harnesses (for example other agent CLIs) are installed later from
  inside the booted pendrive through `ai-app`, without rebuilding the image.

### 6.2 One universal AI configuration

A single canonical layer supplies rules, providers, models, key scopes, and
egress profile choices to every harness:

```text
/etc/ai/                      read-only image defaults
/persist/profile/ai/          user canonical config
  rules/                      shared AGENTS.md and system/task rules
  providers.yaml              provider base URLs and model catalog
  keys.yaml                   vault key IDs only, never secret values
  profiles.yaml               named profiles: direct, vpn, tor, tor+vpn, vpn+tor
  network/dns.yaml            resolver selection per profile (never DHCP/ISP auto)
  mcp/                        shared MCP server definitions
/run/ai-vault/                ephemeral secret materialization only
```

- `ai-agent` adapts the canonical config into each harness's native config/env
  at launch, so Pi, OpenCode, and future installed harnesses share the same
  rules, provider endpoints, model catalog, key references, network profile,
  and tool environment.
- Adding a harness later means adding a thin adapter under the same policy;
  per-harness duplicate rules/keys are avoided.
- AI tool execution, browser automation, MCP servers, and CLI helpers go
  through `ai-run` and therefore inherit the selected egress and key scope.
- The system does not add content filters or provider-policy enforcement to
  AI tools; user instructions and applicable law remain the user's
  responsibility. Workspace-level consent rules for destructive actions and
  external mounts still apply to the agent as an operator policy.

### 6.3 Example launches

```bash
ai-run --net direct       --agent pi
ai-run --net vpn:proton   --agent pi
ai-run --net tor          --agent pi
ai-run --net tor+vpn:warp --agent pi
ai-run --net vpn+tor:proton --agent pi
ai-run --net vpn:riseup   --agent opencode
```

Profiles pin their allowed provider-key set; Tor-only keys are injected only
in Tor/Tor-over-VPN profiles; VPN-required keys only in VPN profiles.

---

## 7. Shell Environment

### 7.1 Default shell: fish

The current `~/.config/fish/config.fish` is chosen as the baseline fish profile,
adapted for the portable image:

- empty greeting (`fish_greeting = ""`);
- `EDITOR`/`VISUAL=vim`;
- `fish_add_path` for `~/.local/bin`, `~/.opencode/bin`, `~/.bun/bin`;
- oh-my-posh with the `kali.omp.json` theme (theme asset bundled in the image);
- `LESSOPEN`/`less -R` configuration;
- `NODE_OPTIONS` heap setting;
- Pi TUI terminal sanity reset hook;
- key loading replaced by the vault-aware hook (no plaintext `~/.keys`).

**Current implementation:** the live-build hook sets fish as the default shell
for `user`, installs the skeleton fish config, and provides `ai-shell` with
`--fish` (bash fallback), `--bash`, and `--rescue`. Vault-aware fish hooks and
conditional `NODE_OPTIONS` sizing remain pending.

**Suggested improvement over the current profile:** make the Node heap bound
conditional on available RAM (for example 4 GB only when total RAM >= 8 GB,
otherwise 2 GB/1 GB) rather than unconditionally setting 4 GB on a portable
image that may run on low-memory hardware. Keep the rest of the profile intact
unless the user later chooses another theme.

### 7.2 Bash fallback

- Bash remains installed as the fallback and rescue shell.
- System scripts target bash/POSIX shell; fish is default for the interactive
  user session, not a hard dependency for boot or recovery.
- Rescue mode and root emergency shell use bash.
- `/bin/sh` remains available for POSIX scripts.

---

## 8. Desktop, Window Managers, Menu, Theme, Wallpapers and Tray

### 8.1 Desktop and window-manager profiles

All desktop/WM options are included as supported, properly configured
profiles, using stable and widely used tooling. Final default/theme choice is
selected during the theme/application selection phase, informed by upstream
documentation, GitHub activity, Reddit r/unixporn, and wider research.

| Option | Session | Menu/launcher | Tray integration |
|---|---|---|---|
| Xfce 4.20 | X11/Xfce | Whisker menu + XDG entries | StatusNotifier/AppIndicator panel plugin + `ai-tray` |
| KDE Plasma 6 | Wayland | Kickoff + XDG entries | Plasma system tray + `ai-tray` SNI |
| Sway | Wayland | Wofi/fuzzel + XDG entries | Waybar tray module + `ai-tray` SNI/JSON |
| Hyprland | Wayland | Wofi/rofi/fuzzel + XDG entries | Waybar tray module + `ai-tray` SNI/JSON |

### 8.2 Window management modes

Every desktop/WM profile exposes a consistent mode switcher through tray,
context menus, and hotkeys; the default mode is **Free (KDE-like)**.

| Mode | Behavior |
|---|---|
| **Free (default)** | Floating/snapping windows placed freely, with optional tiling zones — not forced tiling; KDE-like default |
| **Floating** | Strict floating workflow without automatic tiling |
| **Tiled** | Automatic tiling layouts (master-stack, grid, spiral/dwindle where supported) |
| **Other/layout modes** | WM-specific stacking, monocle, fullscreen, and named layouts exposed in the same menu |

Per-WM implementation uses native features where available and documented
helper scripts/plugins where needed; mode selection and hotkeys are represented
in shared settings so switching desktops preserves the chosen behavior profile.

### 8.3 GUI-first control plane and context menus

- Everything is accessible through GUI windows, tray menus, and right-click
  context menus; TUI/CLI `ai-*` commands remain full-power fallbacks.
- `ai-control` provides central GUI pages: Network/Egress, DNS, Vault, Storage
  & Mounts, File Sharing, Browsers, AI Agents/Harnesses, Remote Desktop, VMs,
  Windows Compatibility, Applications/Chooser, Themes & Wallpapers, Backups,
  Updates, and Diagnostics.
- Right-click contexts are added to desktop, file manager, tray, menu entries,
  device icons, archives, images, documents, and media files: e.g., open in
  app, run under egress profile, mount RO/RW, share via Bluetooth/Wi-Fi/USB,
  convert document, view image, scan/repair, and send to VM.
- `ai-tray` implements StatusNotifierItem/AppIndicator over D-Bus plus a
  fallback standalone GTK/Qt control window and CLI status output, so it works
  on Xfce, KDE, Sway, and Hyprland even when panel tray modules differ.
- XDG desktop entries and menu integration are shared across all desktops.
- Legacy X11/XWayland support is retained for Tor Browser, older apps, and
  no-GPU environments.
- **Current implementation:** `ai-control` provides a Zenity/TUI subset
  (browser/Tor, DNS profile, vault actions, persistence actions, device list,
  chooser, wallpaper cycle, status) and `ai-tray` provides a status/launcher
  entry. Full control-center pages, SNI tray integration, and desktop/file-
  manager context menus remain planned.

### 8.4 Theme, application chooser and wallpapers

- A selection phase provides an **HTML form** and **CSV/XLSX spreadsheet**
  (`config/chooser/applications.html`, `config/chooser/applications.csv`)
  listing categories with candidates and default choices: file managers, text
  editors, coding editors/IDEs, TUI apps, GUI apps, video players, music
  players, browsers, image viewers, document apps, communication apps, remote
  desktop tools, terminal emulators, sharing tools, VM/compat tools, etc.
- Each row includes drop-in boxes for a **custom application name** and
  **custom link/URL**; selections feed `ai-chooser` and the profile generator.
- A shared wallpaper folder (`assets/wallpapers/`) is read by every desktop and
  WM profile. Users can manually cycle next/previous/random or enable timed
  automatic cycling through context menu, tray, hotkeys, or `ai-wallpaper`.
- Shared theme assets, icon sets, cursor sets, fonts, menu structure, and
  wallpaper integration are prepared so every desktop presents the same AI
  launchers, egress menus, vault status, network doctor, and storage controls.
- Final desktop/theme defaults remain selectable through the chooser and the
  signed build profile; no desktop lock-in is introduced.
- **Current implementation:** `ai-chooser` supports open/list/add custom app
  entries; `ai-wallpaper` supports list/set/cycle using shared wallpapers
  (including `assets/wallpapers/default.svg`). Auto/random cycling, hotkeys,
  tray integration, and full selection application remain planned.

---

## 9. Browsers and Applications

### 9.1 Initial browsers

The image includes initially:

- **Google Chrome** (official Google Debian package/repository; redistribution
  terms reviewed at build time)
- **Chromium** (Debian package)
- **ungoogled-chromium** (pinned community build/repository, signature verified)
- **Brave Browser** (official Debian repository/package)
- **Tor Browser** (official bundled release, signature verified)

Additional browsers can be installed later inside the booted pendrive through
`ai-app` or the package manager, with all security and signature checks.

### 9.2 Per-egress browser isolation

- Each egress gets its own browser `--user-data-dir`:

```text
/persist/profile/browser/<browser>/direct/
/persist/profile/browser/<browser>/proton/
/persist/profile/browser/<browser>/riseup/
/persist/profile/browser/<browser>/warp/
/persist/profile/browser/<browser>/tor/
/persist/profile/browser/<browser>/tor-vpn-<provider>/
/persist/profile/browser/<browser>/vpn-over-tor-<provider>/
```

- `ai-browser` enforces a distinct `--user-data-dir` and checks process
  ownership so a browser launched in one egress never attaches to a process in
  another egress.
- Menu entries exist for each initial browser and egress profile; Tor Browser
  is the primary Tor browser, while Chrome/Chromium/Brave can also be launched
  through the Tor egress profile.
- Browser profiles persist in encrypted `@profile`. Migration from another
  machine is explicit user action, never automatic.
- No browser VPN extension is required or enabled by default; egress is
  selected at the OS namespace level. Brave's built-in Tor window still works
  and, when Brave is launched inside a VPN namespace, it becomes Tor-over-VPN.

### 9.3 Applications

- `ai-app install` supports CLI binaries, Python/Node/Bun/Go/Rust projects,
  AppImages, extracted `.deb` payloads, containers via Podman, and GUI apps
  with `.desktop` entries and systemd user services.
- Install modes: **persistent** (`@apps`), **session** (tmpfs, discarded on
  reboot), **system** (`@system-overlay`, snapshot/rollback).
- App manifests declare egress and key needs; launchers invoke through `ai-run`
  so apps get the selected egress and vault scope.
- A complete planned GUI/TUI catalog lives in `TOOLS-AND-APPLICATIONS.md` and in
  the chooser (`config/chooser/applications.html`, `applications.csv`).
- **TUI defaults:** Vim is the default TUI editor; Yazi is the default TUI
  file-manager candidate (ranger/nnn/mc selectable); TUI document readers
  include glow/mdcat/bat, pdftotext+less, chafa/viu, and w3m.
- **File managers:** GUI — Thunar (Xfce default), Dolphin (KDE), plus
  chooser-selectable alternatives; TUI — Yazi/ranger/nnn/mc.
- **Editors/IDEs:** GUI — Kate, Mousepad/gedit-class editors; coding —
  **VSCodium and VS Code side by side** where packaging allows, plus Cursor,
  Zed, JetBrains Toolbox, Android Studio in the chooser. TUI — Vim default,
  Neovim, Helix, Emacs, nano. AI extensions/assistants use vault credentials
  and selected egress profiles; Pi/OpenCode remain first-class harnesses.
- **Documents/images/media:** LibreOffice, Okular, Zathura, Evince, Calibre;
  Pandoc, headless LibreOffice conversion, ebook-convert, Poppler, qpdf,
  Ghostscript, Tesseract, ImageMagick. Lightweight image viewer candidates
  qimgv/nomacs (default chosen in chooser), imv/nsxiv/feh, and chafa/viu TUI;
  codecs cover WebP/AVIF/HEIF/JPEG XL/RAW/TIFF/SVG. Video: mpv (default), VLC,
  Haruna selectable; music: Audacious/Strawberry GUI and cmus/ncmpcpp TUI.
- **Communication:** Telegram Desktop, Discord, Element, additional Matrix
  clients (Fractal, Nheko, SchildiChat, Cinny, Gomuks), **Signal Desktop**,
  WeeChat (IRC TUI), and Mattermost listed in the chooser. irssi is not
  included. Apps launch under the chosen egress profile with vault-held
  credentials.
- **Terminal emulators:** Konsole, Xfce Terminal, foot, Alacritty, WezTerm and
  similar chooser options; shell defaults remain fish with bash fallback.

### 9.4 Remote desktop

- **Remmina + FreeRDP** for RDP/VNC/SPICE client access; **RustDesk** for
  self-hostable remote desktop client/server; **TigerVNC** and `wayvnc` where
  appropriate.
- Launchable from `ai-control`, application menu, and context menus; exposed
  through `ai-rdp`. Remote-desktop server daemons do not auto-start at boot and
  require explicit user enablement.

### 9.5 Cross-device file sharing

`ai-share` and file-manager/desktop context menus provide one integrated
sharing workflow for files, images, and media:

- **Wi-Fi/LAN:** LocalSend as primary cross-platform transfer (Android, iPhone,
  Linux, macOS, Windows), KDE Connect/GSConnect for Android integration, and
  PairDrop/OpenDrop browser-based fallback.
- **Bluetooth:** BlueZ + Blueman + OBEX (`obexd`) send/receive; practical for
  Android and desktop peers. iPhone Bluetooth file-transfer limitations are
  documented rather than hidden.
- **USB:** Android MTP via `mtp-tools`/GVFS/gvfs-mtp/jmtpfs/go-mtpfs; iPhone via
  `libimobiledevice`/`usbmuxd`/`ifuse`; USB mass storage appears unmounted and
  follows the user-mount policy in Section 4.2.
- **TUI/CLI fallback:** croc, qrcp, magic-wormhole as selectable tools, and
  Samba/smbclient/SSHFS/NFS helpers where configured.
- Context menu actions: `Share via Bluetooth`, `Share on Wi-Fi/LAN`, `Send to
  device`, `Receive from device`, and `Mount for transfer`; transfer status is
  visible in tray/UI.

### 9.6 Virtual machines and Windows compatibility

- **VM stack:** QEMU/KVM with libvirt, virt-manager, optional GNOME Boxes,
  OVMF/UEFI, TPM emulation (swtpm), virtio drivers, SPICE/remote viewer, and
  required kernel modules/options (`kvm`, `kvm_intel`/`kvm_amd`, virtio,
  vhost, bridge/tap/tun, USB passthrough, optional VFIO). Host kernel includes
  virtualization and container features needed by the build.
- **Guest operating systems:** Windows, Linux distributions, Android
  (Android-x86/emulator/Waydroid-compatible options), and Hackintosh/macOS
  guests. macOS guests are not distributed; user supplies installation media
  and is responsible for Apple licensing/hardware requirements and compatible
  virtualized hardware configuration.
- **Storage locations:** VM disks can live on the internal pendrive (`@tools/vms`),
  a mounted external drive, or a second pendrive when space is available.
  Storage is selected through `ai-vm`/GUI; remounted devices remain
  user-controlled and never auto-mounted. Snapshots, clone, import, and export
  are supported; storage space checks and warnings are shown before creation.
- **Performance features:** virtio, nested virtualization, multi-queue, USB/GPU
  passthrough where hardware supports it, optional Looking Glass for low-latency
  guest display; TPM/Secure Boot support for Windows 11 guests.
- **Windows apps without a full VM:** Wine, Winetricks, Bottles, Lutris, Steam
  Play/Proton, DXVK/VKD3D, Vulkan drivers and Proton-GE as selectable. Bottles/
  Lutris provide managed prefixes; VMs with GPU passthrough are documented as
  the stronger isolation option for untrusted or incompatible Windows software.
- Compatibility layers and VMs launch only on user action; no guest starts
  automatically at boot.
- **Current implementation:** every non-core profile appends
  `profiles/shared/virtualization.list.chroot` (QEMU/KVM x86/ARM/RISC-V,
  `qemu-utils`, `qemu-user`, libvirt daemon/clients/QEMU driver, virt-manager,
  virtinst, virt-viewer, SPICE, OVMF/OVMF-IA32, swtpm/swtpm-tools,
  libguestfs-tools/guestfish, osinfo-db, dnsmasq-base, bridge-utils, xorriso,
  mtools, squashfs-tools, disk tools). `ai-vm` implements
  `check|list|start|stop|manager|create|android`; `create` launches a user-
  supplied ISO with qemu:///session, UEFI/OVMF, virtio disk/network, and SPICE
  into an already-available storage directory without auto-mounting. The
  live-build hook disables `libvirtd`/`virtlogd`/`virtlockd` at boot and adds
  `user` to the `kvm`, `libvirt`, and `netdev` groups when present.

---

## 10. Development Toolchains and Android

### 10.1 Core language/toolchain baseline

Definitely included:

- **C / C++:** GCC, Clang/LLVM/lld, CMake, Make, Ninja, Meson, pkg-config, GDB,
  strace, ccache.
- **Rust:** rustup/rustc/cargo, clippy, rustfmt, cross/release tooling.
- **JavaScript/TypeScript:** Node 24, pnpm, Bun, TypeScript, build tooling.
- **Python:** Python 3.13, uv, pipx, virtualenv, common build headers.
- **Java / Kotlin:** Temurin 17 and 21, Kotlin, Gradle.
- **PHP, HTML, CSS:** PHP, Composer, HTML/CSS tooling.
- **Shell:** fish (default), bash (fallback), plus scripting utilities.
- **Database languages/tools:** PostgreSQL, MariaDB/MySQL, SQLite, Redis,
  MongoDB, plus CLI clients/drivers; Oracle/SQL Server clients only where
  licensing or drivers permit (otherwise installable later).
- **Other major languages:** Go, Ruby, Lua, Perl, C#/.NET, R, Scala, Elixir/
  Erlang, Dart/Flutter available in the full dev profile or installable later.

### 10.2 Android ROM and app development

- Android SDK + NDK: `cmdline-tools`, `platform-tools`, `adb`, `fastboot`,
  `build-tools`, multiple API platforms, system images, CMake/NDK toolchains.
- **Android Studio** optional/large; core build works with command-line SDK +
  Gradle. Can be installed later via `ai-app`.
- **Virtual Android for testing:** Android Emulator (AVD) with KVM acceleration
  and SwiftShader fallback; AVD images and SDK stored under `/opt/ai/tools`.
  Waydroid (container-based Android) can be added as an optional test runtime
  where the kernel supports it.
- AOSP/ROM dependencies: `repo`, `git`, `git-lfs`, `curl`, `rsync`, `unzip`,
  `bc`, `bison`, `flex`, `libxml2-utils`, `zip`, `zlib1g-dev`, `libssl-dev`,
  `ccache`, `rsync`, `openjdk`, `gcc/clang`, `ninja`, `make`, `python3`.
- Android toolchains and ROM trees can use additional user-mounted storage for
  space; nothing is mounted automatically.
- **Current package layer:** `profiles/shared/android-dev.list.chroot` installs
  Debian's `android-sdk`, SDK common/build-tools/platform-tools packages,
  `adb`, `fastboot`, `aapt`, `apksigner`, `zipalign`, `aidl`, `apktool`,
  `default-jdk`, `gradle`, `kotlin`, `android-udev-rules`, and
  `android-file-transfer`. Debian's snapshot does not include Google's Android
  Emulator, NDK, or modern platform images. The optional `google-android`
  `ai-repo` profile downloads official Google cmdline-tools (pinned URL + SHA-1
  verification from Google's repository XML), installs them under
  `/opt/ai/tools/android-sdk`, and exposes `sdkmanager`/`avdmanager`; enabling
  does not accept the proprietary license: the user runs
  `sdkmanager --licenses` and installs emulator/NDK/platforms/system images
  explicitly. `ai-vm android status|start <avd>` searches
  `/opt/ai/tools/android-sdk/emulator/emulator` (then `$HOME/Android/Sdk` and
  `PATH`) and fails clearly when absent; KVM/QEMU/libvirt are preinstalled.

### 10.3 Apple platform development (iOS/macOS)

- Swift, Clang/Objective-C, SwiftPM, and supporting build tools are provided
  for cross-platform/Apple-oriented source development.
- Full iOS/macOS builds, signing, and simulators require Xcode on macOS, which
  cannot legally/technically run in this Linux image. The workstation supports
  remote builds by connecting to a user-provided Mac over SSH/Tailscale when
  the user enables them; it is not bundled. Running macOS in a VM is separate
  from Apple platform compile tooling and remains the user's legal/hardware
  responsibility.

### 10.4 Linux, BSD, Qubes, Debian and Gentoo development tooling

- **Core/kernel:** build-essential, GCC, Clang/LLVM/LLD, kernel headers/source,
  gdb/lldb, strace/ltrace, perf, bpftrace, pahole, sparse, coccinelle,
  checkpatch, cmake, meson, ninja, pkg-config, git, quilt, patch, ccache.
- **Debian:** dpkg-dev, debhelper, devscripts, debootstrap, sbuild, pbuilder,
  lintian, piuparts where practical.
- **RPM/Gentoo:** rpmbuild, mock, rpmdevtools; Gentoo catalyst and Portage/stage
  tooling documented for isolated build environments.
- **Qubes:** Qubes builder/Qubes-builder-v2 tooling prepared for use in a
  dedicated build VM/container; Debian trixie carries no Qubes packages, so no
  dom0/Qrexec packages are installed in the live image. QEMU/KVM/libvirt and
  generic Debian/RPM build tooling are available for guest/live-build testing.
- **BSD:** bmake, Clang/LLD, QEMU system emulation, BSD development notes and
  procedures; BSD builds run in isolated VMs/containers.
- **Isolation:** Podman/Distrobox/Buildah, libvirt/QEMU/virt-manager; heavy or
  distro-specific builds run in VMs/containers rather than mutating the live
  workstation system.
- **Current package layer:** `desktop-*`, `dev`, and `android` profiles append
  `profiles/shared/live-build-tooling.list.chroot` and
  `android-dev.list.chroot`; all non-core profiles append
  `virtualization.list.chroot`. Debian's snapshot provides `rpm`/`rpm2cpio`,
  `bmake`, `sparse`, `coccinelle`, `debootstrap`, `mmdebstrap`, `pbuilder`,
  `cowbuilder`, `sbuild`, `schroot`, `live-build`, `linux-headers-amd64`,
  `linux-source`, and GRUB/syslinux live tools. Optional official sources are
  integrated through `ai-repo` (Section 10.5): Debian `trixie-backports`
  (enabled, Hyprland), Qubes OS 4.3 Debian trixie domU repo (disabled, key
  bundled), Fedora 44 `mock` container (disabled), Gentoo stage3 Catalyst
  container (disabled), and kernel `checkpatch.pl` extracted from
  `linux-source` (enabled). No dom0 packages are installed in the live image;
  enabling Qubes is restricted to dedicated template/builder VMs.

### 10.5 Optional repository profiles, trust roots and isolated builders

The optional repository layer lives in
`config/includes.chroot/usr/share/ai-pendrive/repos/*.conf`, each sourced by
`usr/lib/ai-pendrive/repo-common.sh` and managed by `usr/local/bin/ai-repo`.
Fields are `ID`, `KIND` (`apt`, `sdk`, `container`, `builtin`), `DEFAULT`,
`RISK_LEVEL`, `DESCRIPTION`, `WHY`, `RISK`, `SOURCE`, plus kind-specific fields
(`URI`/`SUITE`/`COMPONENTS`/`SIGNED_BY`, `URL`/`SHA1`/`SDK_ROOT`, or `IMAGE`).
The same directory carries `README.md` (provenance/risk matrix) and
`fedora-mock.Containerfile` / `gentoo-catalyst.Containerfile`.

State flow:

```text
ai-control GUI/TUI or CLI ai-repo
  -> repo-common.sh loads /usr/share/ai-pendrive/repos/<id>.conf
  -> effective state = /etc/ai-pendrive/repos/<id>.state or conf DEFAULT
  -> high/medium risk: show RISK text; require yes or --yes
  -> apt:       write /etc/apt/sources.list.d/ai-repo-<id>.sources (Signed-By);
                verify ${AI_REPO_ROOT}${SIGNED_BY} exists; optional apt-get update
  -> sdk:       curl -fsSL URL -> SHA-1 check -> unzip under
                /opt/ai/tools/android-sdk/cmdline-tools/latest -> wrappers +
                /etc/profile.d/ai-android-sdk.sh
  -> container: mark enabled; wrappers build local Podman image on first use
  -> builtin:   mark wrapper enabled (checkpatch files extracted by build hook)
  -> disable:   remove source/profile symlink; mark disabled; keep packages/files
```

- **Apt profiles** add only a signed source, never packages. Default enabled
  `debian-backports` is static at
  `/etc/apt/sources.list.d/ai-repo-debian-backports.sources` using
  `deb.debian.org`, `trixie-backports`, and Debian's archive keyring. During
  image build, `desktop-hyprland` passes `--backports true` so `live-build`
  installs Hyprland (`0.55.2+ds-1~bpo13+1` in the pinned snapshot) and matching
  `libhypr*` from `trixie-backports`; the build hook strips `-backports` lines
  from the build `/etc/apt/sources.list` so the runtime uses only `ai-repo`
  sources.
- **Qubes OS** uses a bundled, dearmored official key at
  `/usr/share/keyrings/ai-qubes-os.gpg` (fingerprint
  `1B496066C096FE93D4CF0A6E720415900AB8C804`) and a disabled-by-default apt
  profile for `https://deb.qubes-os.org/r4.3/vm/` (`trixie main`). Only domU
  packages are in that repo; the live image installs none, and docs direct use
  exclusively to a dedicated Qubes template/builder VM. Enabling an apt key
  grants root-level trust to that repo, hence high risk + confirmation.
- **Google Android SDK** uses official cmdline-tools zip
  `commandlinetools-linux-17093898_latest.zip` with SHA-1
  `004febf4fc1c08a429c3a8bb9811ce5b48c69652` from Google's XML; the checksum
  rejects tampered/truncated downloads (SHA-1 is collision-weak, so HTTPS to
  `dl.google.com` is the trust root). `sdkmanager`/`avdmanager` wrappers and
  `ANDROID_HOME`/`ANDROID_SDK_ROOT` profile env are created; license acceptance,
  NDK, emulator, platforms, and system images remain explicit user actions.
- **Fedora mock / Gentoo Catalyst** wrappers (`ai-mock`, `ai-catalyst`) check
  the profile state and Podman presence, build the local image from the shipped
  Containerfile on first use, then run `podman run --rm` with the current
  workspace bind-mounted (`/rpmbuild` for mock, `/build` for catalyst). Both use
  `--privileged` in rootless Podman (per Fedora mock docs, Podman's `--privileged`
  cannot exceed the invoking user's privileges); Catalyst needs it for
  chroot/emerge, mock for buildroot setup. Both share the host kernel, so
  untrusted SRPMs/ebuilds require VM isolation. No container
  image is built during ISO assembly, and no image pull/build happens until the
  user invokes the wrapper while enabled.
- **Kernel checkpatch** is builtin (enabled): the build hook unpacks
  `checkpatch.pl`, `spelling.txt`, and `const_structs.checkpatch` from
  `/usr/src/linux-source-*.tar.xz` into
  `/usr/local/share/ai-pendrive/checkpatch`; `ai-checkpatch` runs
  `perl .../checkpatch.pl --no-tree "$@"` and fails closed if disabled/missing.
- **Tests:** `testbed/test-repo-tools.sh` exercises metadata/defaults, apt
  signed-source enable/disable, Qubes key path/fingerprint, checkpatch wrapper
  args, mock/catalyst Podman command construction, and Google SDK stub
  download/verify/extract/disable, all under a temp `AI_REPO_ROOT`.

### 10.6 Software selection, kernel verification, and hardware support flow

```text
config/chooser/software-catalog.json  (groups > categories > options: packages + repos)
        |  scripts/generate-software-chooser.py
        v
config/chooser/software-groups.html   (browser checkboxes + Save JSON)
        |  user saves
        v
config/software-selection.json        (selected_options[])
        |  scripts/build/build-rootfs.sh (non-core profile)
        v
scripts/build/resolve-selection.py
  -> <work>/config/package-lists/ai-profile.list.chroot
  -> <work>/config/includes.chroot/etc/ai-pendrive/repos-selected.list
        |  live-build config/package-lists/*.list.chroot
        v
rootfs.squashfs + 0150-ai-selection hook enables selected ai-repo profiles
```

- **Authoritative selection:** `config/chooser/software-catalog.json` is the
  machine-readable source of groups/categories/options; each option carries
  Debian package names, default flag, description, and optional repository
  profile ids. The generated HTML embeds the same catalog, renders checkboxes
  per option, and saves `{version, selected_options, selected_by_category,
  packages, repositories}`. `resolve-selection.py` revalidates option ids and
  recomputes packages/repos deterministically (deduplicated); unknown options or
  invalid package names fail the build. If `config/software-selection.json` is
  absent, `build-rootfs.sh` falls back to legacy profile/shared package lists.
- **Always-included base:** `config/package-lists/core.list.chroot` plus
  `profiles/shared/hardware-support.list.chroot` are appended to every profile
  including core: full non-free/GPU/Wi-Fi/Bluetooth/SOF/NVIDIA firmware,
  Intel/AMD microcode, `cryptsetup-initramfs`, NTFS/exFAT/FUSE/LVM/mdadm,
  WireGuard/OpenVPN tools, `perl`, `debian-installer-launcher`, and
  Podman/Buildah/Skopeo/Distrobox/bubblewrap/slirp4netns/rootlesskit/
  fuse-overlayfs/uidmap/catatonit. This resolves profile-dependent missing
  firmware/storage/VPN/container prerequisites.
- **Kernel verification:** `usr/lib/ai-pendrive/check-kernel-config.sh` checks
  `/boot/config-*` against `usr/share/ai-pendrive/kernel/required-config.txt`
  (dm/LUKS/integrity/verity, filesystems, USB/storage, namespaces/cgroups/
  seccomp, netfilter/WireGuard, KVM/VFIO/IOMMU/virtio/vhost/vsock, DRM/audio,
  wireless/Bluetooth, Xen frontends, lockdown/IMA/EVM). Hook
  `0200-ai-kernel-check.hook.chroot` fails the build if any option is absent or
  disabled. `etc/initramfs-tools/conf.d/90-ai-live.conf` sets `MODULES=most`;
  Debian's live-boot hook explicitly adds dm-verity/loop/squashfs/overlay/
  USB-storage/sd_mod/vfat/exfat/ntfs/net modules.
- **Selection hook:** `0150-ai-selection.hook.chroot` reads
  `/etc/ai-pendrive/repos-selected.list` and runs `AI_REPO_NO_UPDATE=1
  /usr/local/bin/ai-repo enable <id> --yes` in the chroot after packages and
  checkpatch extraction. Selecting `google-android` downloads/verifies Google
  cmdline-tools into the image; selecting `kernel-checkpatch` requires
  `linux-source` + `perl` (included by that catalog option); Qubes/mock/catalyst
  enable their source/profile only. Wrappers fail fast on missing prerequisites
  (Podman/Java/checkpatch script).
- **Backports:** `desktop-hyprland` or a selection whose repositories include
  `debian-backports` passes `--backports true` to `lb config`; build hook strips
  build-only snapshot `-backports` entries; runtime source uses `deb.debian.org`.

### 10.7 Dual-mode USB: live image + installed full system, bounded logs

- **Live mode:** hybrid ISO boot via `live-boot`, read-only squashfs,
  optional LUKS2/Btrfs persistence on the `AI_PERSISTENCE` partition; existing
  ephemeral/persistent/snapshot/rescue/wipe modes remain.
- **Installed mode:** `build-rootfs.sh` uses `--debian-installer live`, embedding
  Debian `live-installer` udebs/boot entry; `debian-installer-launcher` is
  installed in every profile and exposed via `ai-stick install-usb` and the
  `ai-install-usb.desktop` launcher (also `ai-control` "Install to USB").
  Booting the ISO and choosing the installer (or launching it from the live
  desktop) installs the live system to a separate target USB/disk as a normal
  writable Debian root using normal `deb.debian.org` binary apt sources so
  `apt update/upgrade` works. Target selection is manual and destructive; never
  install onto the currently booted live USB. Secure Boot/MOK enrollment for
  the installed system remains a documented limitation.
- **Mode detection:** `ai-boot-setup` sets `AI_MODE="installed"` when
  `/proc/cmdline` lacks `boot=live` (and accepts explicit `ai.mode=installed`);
  persistence autostart only runs for persistent/snapshot live modes, so
  installed systems do not try to unlock live persistence.
- **Bounded agent storage/logging:** journald drop-in
  `90-ai-limits.conf` (256M system / 64M runtime / 7-day retention, compressed),
  logrotate `ai-pendrive` (25M max, 3 rotations for `/var/log/ai*.log`),
  tmpfiles `ai-pendrive.conf` (creates `/var/log/ai`, `/var/lib/ai{,/tasks}`,
  `/var/cache/ai` with 7-day cache cleanup), and `ai-storage
  status|check|prune` (`AI_MIN_FREE_MB` default 2048; vacates journal to
  256M/7d and deletes `/var/log/ai` files older than 7 days). These files are
  inherited by installed systems via the live-installer copy.

---

## 11. Package and Component Inventory

### 11.1 Boot, security and base

- Debian 13 live-build, Linux kernel, firmware, firmware-linux-free/nonfree as
  permitted, `systemd`, `systemd-boot`/GRUB/shim, `dm-verity`/`veritysetup`,
  `cryptsetup`, `btrfs-progs`, `nftables`, `iproute2`, `polkit`, `sudo`,
  `network-manager`.

### 11.2 Shell, desktop and UX

- `fish`, `bash`, `vim` (default TUI editor), `neovim`, `nano`, `less`,
  `lesspipe`, `oh-my-posh` + theme; TUI file managers Yazi/ranger/nnn/mc;
  TUI readers glow/mdcat/bat/w3m/chafa/viu.
- Desktop profiles: `xfce4` + panel plugins; `kde-plasma-desktop` (Plasma 6
  Wayland); `sway` + `waybar` + `wofi`; `hyprland` + `waybar` + `wofi`/`fuzzel`.
- Window-mode helpers/plugins for Free (default KDE-like floating/snapping),
  Floating, Tiled, and WM-specific layouts; shared mode switcher via tray,
  context menus, and hotkeys.
- GUI file managers: Thunar, Dolphin, plus chooser selections; GUI text editors
  Kate/Mousepad/gedit-class; terminal emulators Konsole, Xfce Terminal, foot,
  Alacritty, WezTerm.
- Portals, XDG utilities, icon/theme packs, cursor/font packs, `pipewire`,
  `wireplumber`, shared wallpaper folder `assets/wallpapers/` with automatic
  and manual cycling (context menu, hotkeys, tray, `ai-wallpaper`).
- Application chooser assets: `config/chooser/applications.html` and CSV/XLSX
  spreadsheet with categories, defaults, and custom name/link boxes.

### 11.3 Network, VPN, Tor, DNS, browsers

- `wireguard-tools`, `openvpn`, `riseup-vpn`, `wgcf`, `tor`, `torsocks`,
  `privoxy`, `nftables`, `iproute2`, `dnsutils`, `mtr-tiny`, `traceroute`,
  `ethtool`, `iw`, `wireless-regdb`, `tailscale`, `systemd-resolved`,
  `dnscrypt-proxy` (DoH option), `dnsmasq`/resolver tooling as needed.
- DNS UI/config supports Quad9 (default DoH/DoT), Cloudflare, Google, Mullvad,
  NextDNS, custom resolver, and explicit ISP DNS only by manual selection;
  automatic DHCP/ISP DNS is never configured. Per-profile resolver selection,
  no-fallback fail-closed policy, Tor `socks5h`/DNSPort resolution, and leak
  tests are included.
- Egress profiles include `tor+vpn` (Tor-over-VPN) and `vpn+tor`
  (VPN-over-Tor, TCP-capable faults only; WireGuard UDP over Tor fails closed).
- `google-chrome-stable` (official package flow), `chromium`,
  `ungoogled-chromium` (verified build), `brave-browser`, official Tor Browser
  bundle.
- No third-party VPN providers beyond Proton, RiseupVPN, WARP, Tor in the
  initial build.

### 11.4 Vault, storage, sharing and backup

- `age`, `gnupg`, `openssh-client`, `libsecret`, `gnome-keyring`, `cryptsetup`,
  `rclone`, `restic`, `borgbackup`, `rsync`, `sshfs`, `fuse3`, `fuse-overlayfs`,
  `zstd`, `xz-utils`, `7zip`, `par2`, `qpdf`.
- Device visibility and user mounts: `udisks2`, `gvfs`, `gvfs-backends`,
  `gvfs-mtp`, `exfatprogs`, `ntfs-3g`, `btrfs-progs`, `dosfstools`, `e2fsprogs`,
  plus file-manager actions for RW click mount and RO right-click mount; no
  automatic mounting.
- Sharing: `bluez`, `blueman`, `obexd`/BlueZ OBEX, LocalSend, KDE Connect/
  GSConnect, PairDrop/OpenDrop, `mtp-tools`, `jmtpfs`, `go-mtpfs`,
  `libimobiledevice` tools, `usbmuxd`, `ifuse`, `croc`, `qrcp`,
  `magic-wormhole`, `samba`, `smbclient`, `nfs-common`, `sshfs`.

### 11.5 Development, Android, Linux/BSD/distro build tools

- Core compiler/build set: `build-essential`, `clang`, `lld`, `llvm`, `cmake`,
  `ninja-build`, `meson`, `pkg-config`, `gdb`, `lldb`, `strace`, `ltrace`,
  `perf`, `bpftrace`, `pahole`, `sparse`, `coccinelle`, `checkpatch`, `ccache`,
  `autoconf`, `automake`, `libtool`, `patch`, `diffutils`, `quilt`, `git`.
- Kernel/system: `linux-headers`, `linux-source`, `kmod`, `dkms`, `flex`,
  `bison`, `libssl-dev`, `libelf-dev`, `libncurses-dev`, `bc`, `rsync`,
  `device-tree-compiler` where applicable.
- Debian: `dpkg-dev`, `debhelper`, `devscripts`, `debootstrap`, `sbuild`,
  `pbuilder`, `lintian`, `piuparts`; RPM/Gentoo: `rpmbuild`/`rpm2cpio` in the
  shared layer, optional `ai-repo` `fedora-mock` container supplies Fedora
  `mock`, optional `gentoo-catalyst` container supplies Gentoo stage3 +
  `dev-util/catalyst`; Qubes official domU apt repo available via disabled
  `ai-repo` profile for isolated builder/template VMs (no dom0 packages).
- BSD: `bmake`, Clang/LLD, QEMU system emulation, BSD development notes.
- Rust toolchain; Go; Node 24/pnpm/Bun; Python 3.13/uv/pipx; Ruby; PHP/Composer;
  Lua; Perl; R; .NET; Java Temurin 17/21; Kotlin; Gradle.
- Android: current shared layer installs `android-sdk`, common/build-tools/
  platform-tools packages, `adb`, `fastboot`, `aapt`, `apksigner`, `zipalign`,
  `aidl`, `apktool`, `default-jdk`, `gradle`, `kotlin`, udev rules, and
  Android file transfer; Android Emulator/NDK/system images/AVD remain
  post-boot (Android Studio/`sdkmanager`), with QEMU/KVM preinstalled.
- Git stack: `git`, `git-lfs`, `gh`, `glab`, `delta`, `lazygit`, `tig`,
  `pre-commit`, `git-filter-repo`, `gitleaks`.
- Databases: PostgreSQL, MariaDB/MySQL, SQLite, Redis, MongoDB clients/server
  tools as appropriate.

### 11.6 Apps, containers, docs, media and diagnostics

- `podman`, `buildah`, `skopeo`, `distrobox`, `bubblewrap`, `slirp4netns`,
  `rootlesskit`, `fuse-overlayfs`, `uidmap`, `catatonit` (in shared hardware
  layer), `libvirt`, `virt-manager`, QEMU/KVM, OVMF, `swtpm`,
  `virt-viewer`/SPICE, optional GNOME Boxes.
- Documents/conversion: LibreOffice, Okular, Zathura, Evince, Calibre,
  `pandoc`, `poppler-utils`, `tesseract-ocr`, `imagemagick`, `ffmpeg`, `qpdf`,
  Ghostscript, `ebook-convert`, OCR/headless LibreOffice conversion.
- Images/media: lightweight viewer candidates qimgv/nomacs/imv/nsxiv/feh,
  image codecs WebP/AVIF/HEIF/JPEG XL/RAW/TIFF/SVG, TUI chafa/viu, mpv, VLC,
  Haruna optional, Audacious/Strawberry GUI, cmus/ncmpcpp TUI.
- Communication: Telegram Desktop, Discord, Element, Fractal, Nheko,
  SchildiChat, Cinny, Gomuks, Signal Desktop, Mattermost in chooser, WeeChat
  (no irssi).
- Coding editors: VSCodium + VS Code side by side where possible, Cursor, Zed,
  JetBrains Toolbox, Android Studio, Neovim/Helix/Emacs; AI extensions/plugins
  configured for vault and egress.
- Remote desktop: Remmina + FreeRDP, RustDesk, TigerVNC, `wayvnc`.
- Windows compatibility: Wine, Winetricks, Bottles, Lutris, Steam/Proton,
  DXVK/VKD3D, Vulkan drivers, Proton-GE selectable.
- `btop`, `htop`, `ncdu`, `smartmontools`, `nvme-cli`, `rsync`, `ddrescue`
  (disk recovery only), archive/repair utilities.
- Optional profiles: local models (`llama.cpp`/Ollama), cloud/IaC CLIs,
  TeX Live, Jupyter/data-science stack, additional languages.

### 11.7 Virtual machines and application compatibility

- QEMU/KVM (x86 plus ARM/RISC-V/misc, user emulation), libvirt daemon/clients/
  QEMU driver, virt-manager/virtinst/virt-viewer, OVMF/OVMF-IA32, swtpm-tools,
  SPICE client/vdagent, libguestfs-tools/guestfish, osinfo-db, virtio drivers,
  guest tools, nested virtualization, optional VFIO/GPU passthrough and
  Looking Glass (current shared layer: `profiles/shared/virtualization.list.chroot`).
- VM storage locations: internal pendrive (`@tools/vms`), mounted external
  drives, or second pendrives with sufficient space; selected per VM, never
  auto-mounted. Supports Windows, Linux, Android, and Hackintosh/macOS guests
  (user-supplied media and Apple licensing responsibility).
- Windows application compatibility: Wine, Winetricks, Bottles, Lutris,
  Steam Play/Proton, DXVK/VKD3D, Proton-GE; VMs with passthrough for stronger
  isolation.

### 11.8 Exclusions

- Pentesting/hacking/forensics suites and Kali repos (per previous decision).
- Qubes dom0/builder packages installed or enabled by default on the live
  image; the official Qubes OS 4.3 domU repo key/source exists only as a
  disabled-by-default `ai-repo` profile for dedicated template/builder VMs
  (never install dom0 packages; enabling requires explicit risk confirmation).
- Host SSH host keys, credentials, tokens, browser cookies/passwords, or any
  secret inside the ISO or logs.
- Bundled AI harnesses other than Pi and OpenCode initially.
- Automatic mounting of internal/external storage (devices are visible and
  user-mounted by click or right-click RO/RW choice).
- irssi is not included (WeeChat is the IRC TUI).
- Bundled proprietary OS/media images (Windows, macOS/Hackintosh, Android
  images are user-supplied; free Linux/Android test images may be fetched).

---

## 12. Boot Service Minimalism

**Starts automatically at boot (necessary only):**

- systemd/journald, udev, basic kernel/filesystem mounts, LUKS unlock prompt.
- NetworkManager (host networking; no VPN/Tor/Tailscale auto-connect).
- Display manager and the selected desktop/WM session.
- `ai-tray` inside the user desktop session.
- No agents, no browsers, no VPN namespaces, no Tor, no rclone mounts, no
  containers, no Tailscale daemon.

**On demand / disabled by default:**

- `egressd` namespace creation, Tor, Proton/Riseup/WARP tunnels,
  Tor-over-VPN, and VPN-over-Tor.
- `vaultd` (socket-activated; vault unlock is user-triggered).
- Tailscale daemon and authentication.
- rclone/restic/borg backups and mounts.
- Podman/Distrobox containers, Android emulator, local model servers.
- VM guests, Wine/Proton prefix managers, remote-desktop servers.
- Bluetooth/Wi-Fi file-sharing servers and `ai-share` listeners.
- Additional storage mounts (visible in file manager, never auto-mounted).

Users can enable persistent services once after boot; these preferences live in
encrypted `@profile` and are applied on later boots, without adding them to the
signed read-only image.

---

## 13. Repository Structure

```text
ai-pendrive/
├── SPECIFICATION.md          # requirements, constraints, quality gates
├── ARCHITECTURE.md           # this document
├── HANDBOOK.md               # build, boot, usage, recovery
├── TOOLS-AND-APPLICATIONS.md # full planned GUI/TUI app and tool catalog
├── PROJECT_CONTEXT.md        # state snapshot, build state, targets
├── ROADMAP.md                # phased implementation and acceptance gates
├── auto/                     # live-build auto scripts
├── build-env/                # pinned Debian 13 container + snapshot timestamp
├── config/
│   ├── package-lists/        # core live package list
│   ├── includes.chroot/      # /etc configs, systemd units, menus, ai-* helpers
│   │   ├── usr/share/ai-pendrive/repos/ # optional repo profiles/README/Containerfiles
│   │   ├── usr/share/keyrings/ai-qubes-os.gpg # official Qubes 4.3 key (disabled repo)
│   │   ├── etc/apt/sources.list.d/ai-repo-debian-backports.sources
│   │   └── usr/lib/ai-pendrive/repo-common.sh # repo state/config helpers
│   ├── hooks/                # image prep: fish/defaults/services/checkpatch
│   ├── chooser/              # application chooser + software-groups.html/catalog.json
│   ├── software-selection.json # pre-build option ids processed by build-rootfs
│   └── scripts/              # boot, LUKS, storage, persistence helpers
├── runtime/                  # target layout (current helpers live in config/includes.chroot/usr/local/bin)
│   ├── ai-net/               # egressd, provider adapters, ai-net
│   ├── ai-dns/               # resolver profiles, UI config, leak tests
│   ├── ai-vault/             # vaultd, ai-vault, age envelopes
│   ├── ai-run/               # universal network/secret/app launcher
│   ├── ai-browser/           # browser launchers, per-egress profiles
│   ├── ai-agent/             # uniform AI config adapter (Pi, OpenCode)
│   ├── ai-app/               # app installer/rollback
│   ├── ai-control/           # GUI control center
│   ├── ai-chooser/           # app/theme selection apply helper
│   ├── ai-wallpaper/         # shared wallpaper picker/cycler
│   ├── ai-share/             # Bluetooth/Wi-Fi/USB sharing
│   ├── ai-mount/             # visible-device user mount helper
│   ├── ai-vm/                # VM manager and storage placement
│   ├── ai-compat/            # Wine/Proton/Bottles/Lutris manager
│   ├── ai-rdp/               # remote desktop launcher
│   ├── ai-remote/            # rclone/restic/borg
│   ├── ai-stick/             # verify/update/backup/wipe
│   └── ai-tray/              # SNI/AppIndicator + Waybar/panel output
├── providers/
│   ├── direct/  airgap/
│   ├── proton/  riseup/  warp/  tor/
│   └── tailscale/            # installed, disabled by default
├── profiles/
│   ├── core/  dev/  android/  browser/  ai/
│   └── desktop-xfce/  desktop-kde/  desktop-sway/  desktop-hyprland/
├── assets/                   # icons, themes, menu entries
│   └── wallpapers/           # shared wallpapers for all desktops/WMs
├── scripts/                  # build, selection resolver/generator, signing, fetch, keys, CI
├── secrets/                  # gitignored local private keys/credentials
├── testbed/                  # QEMU/libvirt domains and verification scripts
└── logs/                     # Rule 22f ledgers + runtime log subdirectories
```

`runtime/` and `providers/` remain target-layout scaffolds; current runtime
helpers are installed from `config/includes.chroot/usr/local/bin/ai-*`, config
from `config/includes.chroot/etc/`, and hooks from `config/hooks/live/`. Shared
profile package layers live in `profiles/shared/` and are appended by
`scripts/build/build-rootfs.sh`. Source modules stay under 150 lines per
workspace Rule 13; the project is isolated under Rule 21.

---

## 14. Error Handling and Fail-Closed Behavior

- **Network tunnel loss:** namespace loses default route/DNS; no direct
  fallback; UI/tray reports blocked state; reconnect only when user requests or
  auto-reconnect is explicitly configured.
- **DNS/leak hazard:** per-namespace resolver config; no host resolver inside
  VPN/Tor namespaces; no DHCP/ISP DNS fallback; IPv6 default deny; leak checks
  available in `ai-net test-leak`, `ai-dns`, and GUI Network Doctor.
- **VPN-over-Tor transport unsupported:** if the selected VPN cannot run over
  Tor's TCP path, launch fails closed with an explanatory dialog; never silently
  switches to Tor-over-VPN, direct, or non-Tor VPN.
- **Tor unavailable:** apps in Tor/Tor-over-VPN profiles fail closed; no
  fallback to direct or VPN direct path.
- **Vault locked:** commands needing secrets fail with clear prompt; no plaintext
  fallback to `~/.keys`; lock clears tmpfs.
- **RiseupVPN containment failure:** if official client/helper cannot be
  confined to its namespace in QEMU validation, the adapter is not shipped in a
  form that silently uses a host-wide tunnel; fix/wrap or defer.
- **Boot verification failure:** Secure Boot/dm-verity/signature failure refuses
  normal boot with a clear diagnostic; non-Secure Boot reports unverified state.
- **Persistence corruption/tampering:** authenticated LUKS/dm-integrity failure
  refuses mount with recovery instructions; no silent data loss.
- **Storage mount failure:** explicit user-facing error; never auto-mount or
  fall back to exposing unmounted media; locked/encrypted media prompts for
  credentials and does not retry automatically.
- **VM storage unavailable:** VM refuses to start with a clear message if its
  disk path (external/pendrive) is unmounted; prompts user to mount storage,
  never auto-mounts or relocates the disk silently.
- **Sharing failure:** Bluetooth/Wi-Fi/USB transfer errors are surfaced with
  device name and reason; no silent fallback to an open network service.
- **Broken shell:** bash fallback and rescue mode remain usable.

---

## 15. Verification and Cross-References

Implementation acceptance gates are tracked in `ROADMAP.md` (Phase 6). Open
and deferred decisions are tracked in `SPECIFICATION.md` Section 2.4. This
document defines the design; it does not duplicate checklists or decision
registers.

---

## 16. Problem Context

This project creates a portable, encrypted, signed, privacy-respecting Linux
workstation that boots from USB, keeps the host's normal network untouched
unless the user selects an egress profile, provides uniform AI configuration
across harnesses, and gives the user full freedom to install tools and follow
their own legal/ethical responsibilities. The system supplies secure isolation
and verification mechanisms; it does not enforce user conduct or provider
business rules.
