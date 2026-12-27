<!-- HTML sibling: regenerate ONLY via the workspace docs generator script — Rule 18c left-aligned CSS. Never hand-roll pandoc. -->
# Portable AI Workstation USB — Project Context

> **Note:** All documentation and code in this project are purely AI-generated.

## 1. Project Overview

Portable AI workstation on a signed, encrypted Debian 13 live USB. Target is a
secure-by-default bootable environment with encrypted Btrfs persistence,
per-egress network isolation, GUI-first control with TUI fallback, universal
storage, Pi/OpenCode AI runtimes, browsers, development toolchains, portable
VMs, Windows compatibility, and Android development. Platform: Debian GNU/Linux
x86_64; project repository is standalone and public on GitHub.

## 2. Key File Map

| Path | Responsibility | Approx lines |
|---|---|---:|
| `ARCHITECTURE.md` | Design: components, boot/signing, release pipeline, storage, egress/DNS, runtime, apps, VMs | 1010 |
| `SPECIFICATION.md` | Requirements, decisions, upstream rules, standards, gates, lessons | 475 |
| `HANDBOOK.md` | Current/planned user/developer interface, build/release/storage guidance | 380 |
| `config/signing/` | Public MOK cert, Ed25519 release pubkey, signing manifest + README | 4 files |
| `secrets/` | Gitignored local private keys and generated passphrases | local only |
| `TOOLS-AND-APPLICATIONS.md` | Categorized planned GUI/TUI app and tool catalog (Markdown-readable) | 221 |
| `PROJECT_CONTEXT.md` | This state snapshot | 128 |
| `ROADMAP.md` | Implementation phases, completion criteria, acceptance gates | 172 |
| `config/chooser/applications.html` | Interactive catalog/chooser (categories, links, custom app fields) | generated |
| `config/chooser/applications.csv` | Machine-readable catalog for chooser sync | generated |
| `config/chooser/applications.xlsx` | Spreadsheet chooser for manual editing/review | generated |
| `assets/wallpapers/` | Shared wallpaper folder consumed by all desktop/WM profiles | README |
| `scripts/generate-chooser-assets.sh` | Regenerates HTML/CSV/XLSX chooser assets | 7 |
| `scripts/generate-chooser-html.py` | Renders chooser HTML from CSV catalog | 147 |
| `scripts/generate-chooser-xlsx.py` | Renders XLSX chooser from CSV catalog | 92 |
| `scripts/backup/` | Chunked external volume copy/verify, resumable gdrive upload/verify, restore templates, progress dashboard | 11 scripts |
| `.github/workflows/` | CI, core/profile component builds, release assembly (direct or chunked) | 4 workflows |
| `scripts/keys/` | Local key generation, secret audit, credentials backup/restore | 4 scripts |
| `scripts/ci/` | Runner cleanup, release API, asset selection, local signing, gdrive mirror | 7 scripts |
| `scripts/fetch-image.sh` | Fetch/verify/reassemble or stream-verify release to destination | 129 lines |
| `scripts/fetch-stream-repo.sh` | Stream GitHub release assets (direct ISO or chunks) directly into verified ISO | 91 lines |
| `logs/CHANGELOG.md` | Project change history | live |
| `logs/Audit-CHANGELOG.md` | Project security/architecture audit log | live |
| `logs/Action-History.md` | Request/response audit log | live |
| `logs/commands-log.md` | Project command log | live |
| `logs/output-history.md` | Internal rationale ledger | live |
| `logs/researched-ideas.md` | Research findings ledger | live |
| `logs/SESSION_STATE.md` | Session handoff snapshot | live |

Remaining directories `auto/`, `config/package-lists/`, `config/includes.chroot/`,
`config/hooks/`, `config/scripts/`, `runtime/`, `providers/`, `profiles/`,
`testbed/`, and `docs/research/` are scaffolded; live-build image/runtime source
files are still planned. Release/signing/fetch pipeline scripts exist.

## 3. Architecture Summary

Signed Debian 13 live image on USB. UEFI Secure Boot chain (shim/GRUB/UKI),
dm-verity read-only root, LUKS2 authenticated encrypted Btrfs persistence.
Network egress is per-session namespaces with nftables fail-closed isolation:
Proton, RiseupVPN, Tor, WARP, Tor-over-VPN (`tor+vpn`), and VPN-over-Tor
(`vpn+tor`, TCP-capable transport) plus direct host path; Tailscale installed
but disabled. DNS is never automatic ISP/DHCP DNS; Quad9 DoH/DoT is default and
all other resolvers are UI/text selectable. GUI/control-center/tray/context
menus are primary with complete TUI/CLI fallback. Desktops: Xfce default, KDE
Plasma Wayland, Sway, Hyprland, with Free (default KDE-like), Floating, Tiled,
and WM layouts. Shared wallpapers live in `assets/wallpapers/`. All detected
storage is visible but never auto-mounted: click mounts RW, right-click offers
read-only. VMs (Windows/Linux/Android/Hackintosh) use QEMU/KVM and user-supplied
media on user-mounted internal/external/pendrive storage; Wine/Proton/Bottles/
Lutris provide compatibility layers. Universal storage and one canonical
Pi/OpenCode configuration via encrypted vault. See `ARCHITECTURE.md` for
design details and `TOOLS-AND-APPLICATIONS.md` for the full catalog.

## 4. Database / Data Layer

No application database. Data layer is the LUKS2 + Btrfs persistence partition
with subvolumes for root/home/state/snapshots (planned); encrypted vault for
credentials; ISO/rootfs is immutable dm-verity. VM disks and wallpapers/user
content live in persistence or user-mounted external media.

## 5. Build State

- Current image build: **minimal core 0.1.0 built on GitHub Actions** from the
  `live-build` core skeleton; full runtime/security layers and other profiles
  remain pending.
- Published release: `v0.1.0-core` at
  https://github.com/octal-illumination/ai-pendrive/releases/tag/v0.1.0-core —
  direct asset `ai-pendrive-0.1.0-core-amd64.iso` (963,864,576 B, SHA256
  `282bdf002b0f7834baf30c943a2d9ee930669ed44422f09381d00f8e75074842`),
  `manifest.json`, `SHA256SUMS`, and `SHA256SUMS.sig` (Ed25519 signature
  verified locally). Rebuilt by hosted assembly run `52154907010` and
  republished `2026-12-27T18:56:23Z` in direct mode.
- Component draft release: `build-0.1.0-core` contains one core bundle chunk
  (`component-core.tar.zst.part.000`, 940,568,877 B) + manifest/SHA256SUMS.
- Release artifacts: direct ISO when <=1900 MiB, otherwise `<1.9 GiB` chunks,
  plus `manifest.json`, `SHA256SUMS`, `SHA256SUMS.sig`; streaming fetch writes
  verified final ISO for either delivery mode. `v0.1.0-core` is now published
  as a single direct ISO asset; future builds use conditional direct/chunked
  publishing automatically.
- Artifact directories/out/ are gitignored; hosted GitHub runners build
  unsigned components and assemble chunks, local trusted host signs metadata
  (done for `v0.1.0-core`), optional gdrive-crypt mirror via
  `scripts/ci/sync-gdrive-release.sh` (not done for this release).
- Signing keys generated locally: RSA-4096 MOK cert in `config/signing/`,
  Ed25519 release pubkey; private keys/passphrases in gitignored `secrets/`,
  backed up to `gdrive-crypt:ai-pendrive/credentials/` (remote already encrypted).
- No partition image, VM image, or USB write has been created; no physical
  target attached or written.
- Build-host feasibility checked 2026-12-27: current Fedora 42 Qubes AppVM
  (`Qubes dev AppVM`, 4 vCPU, 9 GiB RAM, no `/dev/kvm`) has 17G free persistent
  `/home`, 72G volatile `/`, rootful podman 5.8.2 with no Debian 13 image, and
  no `swtpm`; full Phases 1–6 build/KVM gates are not feasible here. Minimal
  core build was completed on GitHub hosted runners instead.

## 6. Active Features

- Architecture/spec/handbook/roadmap/context approved and updated with all
  requirements (DNS, VPN/Tor both directions, GUI-first, remote desktop,
  sharing, VMs/compat, communication/docs/image/media/TUI catalogs, editors,
  visible user-mounted storage, chooser/wallpapers, window modes).
- Complete core documentation set with HTML siblings; tools catalog and
  HTML/CSV/XLSX chooser assets generated.
- Project directory scaffold, wallpaper folder, scripts, and logs ledgers exist.
- Chunked backup tooling exists under `scripts/backup/`: external volume copy/verify, resumable gdrive upload/verify, restore scripts, path auto-discovery (`resolve-paths.sh`), and `progress.py` dashboard with auto-start of pending verification, per-chunk/overall upload ETA, and overall verification ETA.
- Active SanDisk 64GB backup: Passport copy + verify complete, gdrive upload complete (115/115 chunks), gdrive verification running (global raw sha256 pass); detached watcher runs `finalize.py` after `VERIFY OK`.
- Standalone public GitHub repository at project root (`main` branch, remote
  `origin`); personal paths/usernames scrubbed from docs/logs/history; runtime
  and secret paths ignored via `.gitignore`.
- Local signing keys generated and backed up to gdrive-crypt; release pipeline
  workflows, conditional direct/chunked publisher, streaming verified fetch,
  and gdrive release mirror scripts present; minimal core live-build succeeds in CI and published
  `v0.1.0-core` as a verified, signed public release. Full runtime image
  implementation and other profiles remain pending.

## 7. Pending / In-Progress

Ordered work is in `ROADMAP.md`:

0. Back up local signing material to `gdrive-crypt:ai-pendrive/credentials/` (done at pipeline setup; rerun after key rotation).
1. Phase 1 — isolated build/signing pipeline and boot foundation (workflows/signing/fetch and minimal core live-build done; signed UEFI boot chain, dm-verity, LUKS2 partitioning, boot modes, full image implementation pending).
2. Phase 2 — vault, storage mount behavior, fish/bash shells.
3. Phase 3 — egress namespaces/providers (both Tor/VPN dirs), DNS policy, Tailscale manual.
4. Phase 4 — desktops/window modes, GUI control/context menus, chooser/wallpapers, browsers, comms/docs/media, sharing/remote desktop, AI runtime, app manager.
5. Phase 5 — QEMU/KVM VMs, Wine/Proton compatibility, dev/Android/Linux/BSD/distro toolchains.
6. Phase 6 — QEMU and physical hardware verification gates.

## 8. Known Issues

- Only the minimal core live-build skeleton is implemented; runtime/security
  tools and most build commands in `HANDBOOK.md` remain planned. Published
  `v0.1.0-core` is minimal and not yet hardware-validated.
- Open decisions tracked in `SPECIFICATION.md` §2.4: final desktop/theme and
  chooser defaults, MOK enrollment UX, RiseupVPN and VPN-over-Tor QEMU
  validation, fish profile tweaks, Android emulator acceleration, additional
  providers/harnesses, VM/Hackintosh validation.
- VSCodium and VS Code side-by-side packaging must be verified where upstream
  packaging/repos conflict.
- VPN-over-Tor needs a TCP-capable transport (WireGuard UDP cannot traverse
  Tor directly); unsupported configs fail closed.
- Hackintosh/macOS guests depend on compatible hardware, KVM, and Apple
  licensing; no OS media is supplied.
- Current fish profile suggestions (conditional Node heap, vault key hook) are
  not yet implemented.

## 9. Connected Targets

- Build host: Debian 13 (planned isolated VM/container), not connected. Local
  development environment: Fedora 42 Qubes AppVM, 4 vCPU, 9 GiB RAM, no
  `/dev/kvm`; rootful podman; ~17G free persistent home, ~72G free volatile
  root; `swtpm` absent. No stateful mount/assembly executed on host. Re-run
  ephemeral `df -h` if storage numbers are needed for a build decision.
- Emulator/test: QEMU 9.2.4 and `edk2-ovmf` installed in the workspace VM
  (TCG only; no KVM); no target configured yet.
- Physical USB/device: none attached or written.
- Remote Mac for Apple builds: none configured.

## 10. Last Updated

2026-12-28T00:08:52+05:30 — build agent (conditional direct/chunked release publishing)
