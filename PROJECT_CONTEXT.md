<!-- HTML sibling: regenerate ONLY via the workspace docs generator script — Rule 18c left-aligned CSS. Never hand-roll pandoc. -->
# Portable AI Workstation USB — Project Context

> **Note:** All documentation and code in this project are purely AI-generated.

## 1. Project Overview

Portable AI workstation on a signed, encrypted Debian 13 live USB. Target is a
secure-by-default bootable environment with encrypted Btrfs persistence,
per-egress network isolation, GUI-first control with TUI fallback, universal
storage, Pi/OpenCode AI runtimes, browsers, development toolchains, portable
VMs, Windows compatibility, and Android development. Platform: Debian GNU/Linux x86_64; standalone public GitHub repository.

## 2. Key File Map

| Path | Responsibility | Approx lines |
|---|---|---:|
| `ARCHITECTURE.md` | Design: components, boot/signing, release pipeline, storage, egress/DNS, runtime, apps, VMs | 1018 |
| `SPECIFICATION.md` | Requirements, decisions, upstream rules, standards, gates, lessons | 512 |
| `HANDBOOK.md` | Current/planned user/developer interface, build/release/storage guidance | 407 |
| `TOOLS-AND-APPLICATIONS.md` | Categorized planned GUI/TUI app and tool catalog (Markdown-readable) | 221 |
| `PROJECT_CONTEXT.md` | This state snapshot | ~161 |
| `ROADMAP.md` | Implementation phases, completion criteria, acceptance gates | 174 |
| `build-env/` | Pinned Debian 13 build container, snapshot timestamp, snapshot apt sources | 3 files |
| `config/apt/apt.conf` | Snapshot-friendly apt settings for build chroot and container | 4 |
| `scripts/build/run-in-build-env.sh` | Build/enter pinned Debian 13 container for local and CI builds | 47 |
| `config/signing/` | Public MOK cert, Ed25519 release pubkey, signing manifest + README | 4 files |
| `secrets/` | Gitignored local private keys and generated passphrases | local only |
| `config/chooser/applications.{html,csv,xlsx}` | Interactive catalog and machine/spreadsheet chooser assets | generated |
| `scripts/generate-chooser-*` | Regenerate chooser HTML/CSV/XLSX from catalog | 3 files |
| `scripts/backup/` | Chunked external-volume copy/verify, resumable gdrive upload/verify, restore, ETA dashboard | 11 scripts |
| `.github/workflows/` | CI, core/profile component builds, release assembly, hosted QEMU smoke test | 5 workflows |
| `testbed/run-qemu-smoke.py` | QEMU smoke coordinator: direct/UEFI/all modes, acceleration selection, run directory | 47 |
| `testbed/qemu_serial_smoke.py` | Direct-kernel serial boot and core-tool smoke test | 117 |
| `testbed/qemu_uefi_smoke.py` | OVMF/UEFI boot, firmware discovery, boot-key entry, screenshot capture | 127 |
| `scripts/keys/`, `scripts/ci/` | Local key generation/secret audit/backup; runner cleanup, release API/signing/mirror helpers | 11 scripts |
| `scripts/fetch-image.sh`, `scripts/fetch-stream-repo.sh` | Fetch/verify/reassemble or stream-verify GitHub release assets | 220 |
| `assets/wallpapers/` | Shared wallpaper folder consumed by all desktop/WM profiles | README |
| `logs/` | CHANGELOG, Audit, Action-History, commands-log, output/research, SESSION_STATE ledgers | live |

Remaining directories `auto/`, `config/package-lists/`, `config/includes.chroot/`,
`config/hooks/`, `config/scripts/`, `runtime/`, `providers/`, `profiles/`, and
`docs/research/` are scaffolded; `testbed/` contains the QEMU smoke harness.
The pinned build environment and minimal live-build core configuration exist;
full image/runtime source files are still planned.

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
  remain pending. Build environment is defined in `build-env/` with Debian
  snapshot `20261227T000000Z`, pinned base image digest, and shared
  `scripts/build/run-in-build-env.sh` wrapper used by local builds and both
  component workflows.
- Published release `v0.1.0-core` (https://github.com/octal-illumination/ai-pendrive/releases/tag/v0.1.0-core):
  direct ISO `ai-pendrive-0.1.0-core-amd64.iso` (963,864,576 B, SHA256
  `282bdf002b0f7834baf30c943a2d9ee930669ed44422f09381d00f8e75074842`), signed
  metadata verified locally; assembly run `52154907010`, republished
  `2026-12-27T18:56:23Z`. Component draft `build-0.1.0-core` holds one core chunk.
- Release assets publish direct when <=1900 MiB, otherwise `<1.9 GiB` chunks;
  signing stays local, keys are in gitignored `secrets/` backed up to encrypted
  `gdrive-crypt:ai-pendrive/credentials/`. No partition/VM image or USB write
  exists; no physical target attached or written.
- Local build-host feasibility (2026-12-27): Fedora 42 Qubes AppVM, 4 vCPU,
  9 GiB RAM, no `/dev/kvm`, 17G free persistent `/home`, 72G volatile `/`,
  rootful podman, no `swtpm`; full phases 1–6 are not feasible locally.

## 6. Active Features

- Requirements, core docs/HTML siblings, tools catalog, and chooser assets
  (HTML/CSV/XLSX) complete; scaffold and wallpaper folder exist.
- Backup tooling exists under `scripts/backup/` with resumable gdrive
  verification and ETA dashboard. Active SanDisk 64GB backup: Passport copy +
  verify complete, gdrive upload complete (115/115 chunks), global raw sha256
  verification running; watcher runs `finalize.py` after `VERIFY OK`.
- Standalone public GitHub repo (`main`, origin); personal paths/usernames
  scrubbed; runtime and secret paths ignored. Release pipeline workflows,
  conditional direct/chunked publisher, streaming verified fetch, and gdrive
  release mirror scripts exist; minimal core live-build succeeds in CI and
  published `v0.1.0-core` as a verified, signed public release.
- QEMU smoke harness (`testbed/`) supports direct-kernel serial and OVMF/UEFI
  screenshot runs with firmware discovery and automatic KVM/TCG selection.
  Read-only hosted workflow `.github/workflows/qemu-smoke.yml` downloads and
  verifies the release, runs direct/UEFI/all modes, OCRs UEFI screenshots, and
  uploads artifacts. Hosted QEMU smoke passed on `v0.1.0-core` in run
  `52191057618` (KVM): direct checks all true, UEFI 7 nonblank PNGs, OCR
  detected `debian login: user (automatic login)`; local UEFI run incomplete.
  Programmatic dispatch uses `repository_dispatch` event `qemu-smoke` because
  the available fine-grained token lacks `actions:write`.

## 7. Pending / In-Progress

Ordered work is in `ROADMAP.md`:

0. Back up local signing material to `gdrive-crypt:ai-pendrive/credentials/` (done at setup; rerun after key rotation).
1. Phase 1 — build/signing pipeline and boot foundation (workflows/signing/fetch/minimal core build/pinned build environment done; signed UEFI chain, dm-verity, LUKS2 partitioning, boot modes, full image pending).
2. Phase 2 — vault, storage mount behavior, fish/bash shells.
3. Phase 3 — egress namespaces/providers (both Tor/VPN dirs), DNS policy, Tailscale manual.
4. Phase 4 — desktops/window modes, GUI control/context menus, chooser/wallpapers, browsers, comms/docs/media, sharing/remote desktop, AI runtime, app manager.
5. Phase 5 — QEMU/KVM VMs, Wine/Proton compatibility, dev/Android/Linux/BSD/distro toolchains.
6. Phase 6 — QEMU and physical hardware verification gates; hosted QEMU smoke workflow passed (run `52191057618`), local UEFI screenshot run incomplete.

## 8. Known Issues

- Only the minimal core live-build skeleton is implemented; runtime/security
  tools and most `HANDBOOK.md` build commands remain planned. Published
  `v0.1.0-core` is minimal and not hardware-validated.
- Open decisions (`SPECIFICATION.md` §2.4): desktop/theme and chooser defaults,
  MOK enrollment UX, RiseupVPN and VPN-over-Tor QEMU validation, fish profile
  tweaks, Android emulator acceleration, additional providers/harnesses,
  VM/Hackintosh validation. VSCodium + VS Code side-by-side packaging needs
  upstream conflict verification.
- VPN-over-Tor needs a TCP-capable transport (WireGuard UDP cannot traverse Tor
  directly); unsupported configs fail closed. Hackintosh/macOS guests depend on
  compatible hardware, KVM, and Apple licensing; no OS media supplied.
- Fish profile suggestions (conditional Node heap, vault key hook) are not yet implemented.
- Hosted QEMU smoke passed on `ubuntu-24.04` with KVM available in run
  `52191057618`; UEFI harness sends Enter to the Debian boot menu and OCR is a
  boot-text heuristic, not a full graphical-session or hardware test. The
  available fine-grained token lacks `actions:write`; use `repository_dispatch`
  (`event_type=qemu-smoke`) instead of the Actions dispatch endpoint.

## 9. Connected Targets

- Build host: Debian 13 (planned isolated VM/container), not connected. Local
  development: Fedora 42 Qubes AppVM, 4 vCPU, 9 GiB RAM, no `/dev/kvm`, rootful
  podman, ~17G free home, ~72G volatile root, `swtpm` absent.
- Emulator/test: QEMU 9.2.4 + `edk2-ovmf` in workspace VM (TCG only; no KVM).
  Hosted QEMU smoke runs on `ubuntu-24.04` Actions runners (KVM available and
  verified in run `52191057618`; TCG fallback configured).
- Physical USB/device: none attached or written. Remote Mac for Apple builds: none configured.

## 10. Last Updated

2026-12-28T13:40:00+05:30 — build agent (pinned Debian 13 build environment and snapshot config added)
