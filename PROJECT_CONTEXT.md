<!-- HTML sibling: regenerate ONLY via the workspace docs generator script — Rule 18c left-aligned CSS. Never hand-roll pandoc. -->
# Portable AI Workstation USB — Project Context

> **Note:** All documentation and code in this project are purely AI-generated.

## 1. Project Overview

Portable AI workstation on a signed, encrypted Debian 13 live USB: secure-by-default
boot, encrypted Btrfs persistence, fail-closed per-egress networking, GUI-first
control with TUI fallback, universal storage, Pi/OpenCode runtimes, browsers,
dev toolchains, portable VMs, Windows compatibility, and Android development.
Platform: Debian GNU/Linux x86_64; standalone public GitHub repository.

## 2. Key File Map

| Path | Responsibility | Approx lines |
|---|---|---:|
| `ARCHITECTURE.md` | Design: components, boot/signing, release pipeline, storage, egress/DNS, runtime, apps, VMs | 1029 |
| `SPECIFICATION.md` | Requirements, decisions, upstream rules, standards, gates, lessons | 522 |
| `HANDBOOK.md` | Current/planned user/developer interface, build/release/storage guidance | 445 |
| `TOOLS-AND-APPLICATIONS.md` | Categorized planned GUI/TUI app and tool catalog (Markdown-readable) | 221 |
| `ROADMAP.md` | Implementation phases, completion criteria, acceptance gates | 175 |
| `build-env/`, `config/apt/apt.conf` | Pinned Debian 13 build container, snapshot timestamp/sources, expiry override | 4 files |
| `scripts/build/run-in-build-env.sh`, `build-rootfs.sh` | Pinned container wrapper; live-build rootfs/core bundle builder | 47 / 58 |
| `scripts/build/assemble-iso.sh` | Hybrid ISO assembly; verity sidecars, MOK media, optional boot signing/cfg enforcement | 114 |
| `scripts/build/make-verity.sh`, `sign-boot.sh`, `make-persistence.sh` | dm-verity/roothash/PKCS7; MOK PE signing + manifest; explicit LUKS2 integrity + Btrfs formatter | 68 / 91 / 98 |
| `testbed/test-*.sh` | Offline Phase 1 helper and assemble-iso stub tests | 128 / 123 |
| `config/signing/`, `config/mok/` | Public MOK cert/der, Ed25519 release pubkey, manifest/README; enrollment media text | public only |
| `secrets/` | Gitignored local private keys and generated passphrases | local only |
| `config/chooser/applications.{html,csv,xlsx}` | Interactive catalog and machine/spreadsheet chooser assets | generated |
| `scripts/generate-chooser-*`, `scripts/backup/` | Chooser generation; external-volume/gdrive backup, restore, verification, ETA dashboard | 14 scripts |
| `.github/workflows/` | CI, core/profile component builds, release assembly, hosted QEMU smoke test | 5 workflows |
| `testbed/*.py` | QEMU smoke coordinator/harnesses: direct serial, OVMF UEFI screenshots, firmware discovery | 291 |
| `scripts/keys/`, `scripts/ci/` | Local key generation/secret audit/backup; runner cleanup, release API/signing/mirror helpers | 11 scripts |
| `scripts/fetch-image.sh`, `scripts/fetch-stream-repo.sh` | Fetch/verify/reassemble or stream-verify GitHub release assets | 220 |
| `assets/wallpapers/`, `logs/` | Shared wallpaper folder (README); project ledgers and runtime log subdirs | live |

Remaining directories (`auto/`, `config/{package-lists,includes.chroot,hooks,scripts}/`,
`runtime/`, `providers/`, `profiles/`, `docs/research/`) are scaffolded; minimal
live-build core config and Phase 1 helpers exist; full image/runtime source is planned.

## 3. Architecture Summary

Debian 13 live USB with UEFI Secure Boot chain (shim/GRUB/UKI), dm-verity root,
and LUKS2 authenticated-encrypted Btrfs persistence. Egress uses per-session
nftables namespaces (Proton, RiseupVPN, Tor, WARP, `tor+vpn`, `vpn+tor`,
direct, airgap; Tailscale installed but boot-disabled); DNS defaults to Quad9
DoH/DoT, never automatic ISP/DHCP, with UI/text overrides. GUI/control-center/
tray/context menus are primary with full TUI/CLI fallback. Desktops: Xfce
default, KDE Plasma Wayland, Sway, Hyprland; shared wallpapers in
`assets/wallpapers/`. Storage is visible but never auto-mounted. QEMU/KVM VMs
use user-supplied media on user-mounted storage; Wine/Proton/Bottles/Lutris
provide compatibility layers. See `ARCHITECTURE.md` and `TOOLS-AND-APPLICATIONS.md`.

## 4. Database / Data Layer

No application database. Persistence is LUKS2 + Btrfs with `@`/`@home`/`@state`/
`@snapshots` subvolumes (formatter exists, integration pending); encrypted vault
for credentials; immutable dm-verity ISO/rootfs; VM disks on user-mounted storage.

## 5. Build State

- **Minimal core 0.1.0** built by GitHub Actions from `live-build` skeleton; full
  runtime/security layers and other profiles pending. Build env: `build-env/`,
  Debian snapshot `20261227T000000Z`, pinned base digest, shared container wrapper.
- Phase 1 helpers (dm-verity, MOK signing, LUKS2/Btrfs formatter, assembly wiring)
  implemented locally with offline stub tests; no signed local ISO rebuilt yet.
- Published `v0.1.0-core` (https://github.com/octal-illumination/ai-pendrive/releases/tag/v0.1.0-core):
  direct ISO `ai-pendrive-0.1.0-core-amd64.iso` (963,864,576 B, SHA256
  `282bdf002b0f7834baf30c943a2d9ee930669ed44422f09381d00f8e75074842`), signed
  metadata verified locally; assembly run `52154907010`; draft `build-0.1.0-core`.
- Releases publish direct when <=1900 MiB, otherwise `<1.9 GiB` chunks; signing
  stays local (`secrets/`, backed up to `gdrive-crypt:ai-pendrive/credentials/`).
  No partition/VM image, USB write, or physical target exists/was written.
- Local build host (2026-12-27): Fedora 42 Qubes AppVM, 4 vCPU, 9 GiB RAM, no
  `/dev/kvm`, ~17G home, ~72G volatile root, rootful podman, no `swtpm`.

## 6. Active Features

- Core docs/HTML siblings, tools catalog, chooser assets, scaffold, wallpaper
  folder, backup tooling, key tooling, repo hygiene, release pipeline, streaming
  verified fetch, and gdrive release mirror exist.
- Phase 1 helpers: `make-verity.sh` (live-boot sidecars), `sign-boot.sh` (PE/COFF
  MOK signing + manifest), `make-persistence.sh` (explicit LUKS2 integrity +
  Btrfs subvolumes), `assemble-iso.sh` wiring (public MOK media, signed local
  artifacts/verity, enforcement cfg flag; unsigned hosted path preserved),
  `build-rootfs.sh` UEFI Secure Boot enable, `config/mok/ENROLL.txt`.
- QEMU smoke harness supports direct-kernel serial and OVMF/UEFI screenshots;
  hosted workflow downloads/verifies release, runs direct/UEFI/all, OCRs UEFI
  screenshots, uploads artifacts. Hosted run `52191057618` passed on KVM
  (`v0.1.0-core`): direct checks true, UEFI 7 nonblank PNGs, OCR detected
  `debian login: user (automatic login)`; local UEFI run incomplete. Dispatch via
  `repository_dispatch` `qemu-smoke` because token lacks `actions:write`.

## 7. Pending / In-Progress

Ordered work is in `ROADMAP.md`:
0. Back up local signing material to `gdrive-crypt:ai-pendrive/credentials/` (done; rerun after rotation).
1. Phase 1 — workflows/signing/fetch/minimal core build/pinned env done; integrity/signing/persistence helpers + tests done; signed UEFI end-to-end build/QEMU validation, UKI creation, boot modes, signed IPv6/MAC overrides, write-usb, full image pending.
2. Phase 2 — vault, storage mount behavior, fish/bash shells.
3. Phase 3 — egress namespaces/providers (both Tor/VPN dirs), DNS policy, Tailscale manual.
4. Phase 4 — desktops/window modes, GUI control/context menus, chooser/wallpapers, browsers, comms/docs/media, sharing/remote desktop, AI runtime, app manager.
5. Phase 5 — QEMU/KVM VMs, Wine/Proton compatibility, dev/Android/Linux/BSD/distro toolchains.
6. Phase 6 — QEMU and physical hardware verification gates; hosted QEMU smoke passed (`52191057618`), local UEFI run incomplete.

## 8. Known Issues

- Published `v0.1.0-core` is minimal, unsigned, and not hardware-validated; runtime
  tools and most `HANDBOOK.md` commands remain planned.
- Signed Secure Boot path is wired in scripts but not built/booted end-to-end;
  live-build boots kernel/initrd directly (no UKI creation yet); hosted releases
  omit signatures/enforcement. Enforcement needs local signed build + MOK enroll.
- Open decisions (`SPECIFICATION.md` §2.4): desktop/theme and chooser defaults,
  MOK enrollment UX, RiseupVPN and VPN-over-Tor QEMU validation, fish tweaks,
  Android acceleration, additional providers/harnesses, VM/Hackintosh validation.
- VPN-over-Tor needs TCP transport; unsupported configs fail closed. Hackintosh
  needs compatible hardware/KVM and Apple licensing; no OS media supplied.
- Fish suggestions (conditional Node heap, vault key hook) not implemented.
- UEFI smoke OCR is a boot-text heuristic, not a graphical/hardware test.

## 9. Connected Targets

- Build host: Debian 13 isolated VM/container (planned, not connected). Local:
  Fedora 42 Qubes AppVM, 4 vCPU, 9 GiB RAM, no `/dev/kvm`, rootful podman,
  `swtpm` absent.
- Emulator/test: QEMU 9.2.4 + `edk2-ovmf` (TCG only); hosted QEMU smoke on
  `ubuntu-24.04` runners (KVM verified run `52191057618`, TCG fallback).
- Physical USB/device: none attached or written. Remote Mac: none configured.

## 10. Last Updated

2026-12-29T02:40:00+05:30 — build agent (Phase 1 helpers, assembly wiring, docs/tests)
