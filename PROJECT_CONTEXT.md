<!-- HTML sibling: regenerate ONLY via the workspace docs generator script — Rule 18c left-aligned CSS. Never hand-roll pandoc. -->
# Portable AI Workstation USB — Project Context

> **Note:** All documentation and code in this project are purely AI-generated.

## 1. Project Overview

Portable AI workstation on a signed, encrypted Debian 13 live USB: secure-by-default
boot, encrypted Btrfs persistence, fail-closed per-egress networking, GUI-first
control with TUI fallback, universal storage, Pi/OpenCode runtimes, browsers,
dev toolchains, portable VMs/Android/SDK, Windows compatibility, and Linux/BSD/
Debian/RPM build tooling. Platform: Debian GNU/Linux x86_64; public GitHub repo.

## 2. Key File Map

| Path | Responsibility | Approx lines |
|---|---|---:|
| `ARCHITECTURE.md` | Design: components, boot/signing, release, storage, egress/DNS, runtime, apps, VMs, helper status | 1060 |
| `SPECIFICATION.md` | Requirements, decisions, upstream rules, standards, gates, lessons (LL-001..LL-028) | 545 |
| `HANDBOOK.md` | Current/planned user/developer interface, build/release/storage/virtualization guidance | 500 |
| `TOOLS-AND-APPLICATIONS.md` | Categorized planned GUI/TUI app and tool catalog | 221 |
| `ROADMAP.md` | Implementation phases, completion criteria, acceptance gates | 175 |
| `build-env/`, `config/apt/apt.conf` | Pinned Debian 13 build container, snapshot timestamp/sources, expiry override | 4 files |
| `scripts/build/run-in-build-env.sh`, `build-rootfs.sh` | Pinned container wrapper; live-build rootfs/core builder + shared profile layer append | 47 / 74 |
| `scripts/build/assemble-iso.sh`, `inject-boot-menu.py` | Hybrid ISO assembly; verity/MOK/signing; GRUB boot-mode/override menu injection | 115 / 90 |
| `config/includes.chroot/usr/local/bin/ai-*`, `usr/lib/ai-pendrive/common.sh`, `etc/` | Runtime helpers (vault, dns, net, run, browser, mount, wallpaper, chooser, persistence, vm, control, tray) + static sysctl/NM/DNS/lightdm/sudoers/units/autostart | 32 files |
| `config/hooks/live/0100-ai-defaults.hook.chroot` | Build hook: fish default/config, user groups, sudoers mode, service enable/disable | 35 |
| `profiles/shared/{virtualization,live-build-tooling,android-dev}.list.chroot` | Shared layers appended to non-core profiles (QEMU/KVM/libvirt/OVMF/swtpm/SPICE, build tooling, Android SDK) | 59 / 50 / 21 |
| `profiles/desktop-xfce/packages.list.chroot` | Full workstation desktop package list (170 packages, snapshot-validated) | 175 |
| `config/signing/`, `config/mok/` | Public MOK cert/der, Ed25519 release pubkey, manifest/README; enrollment text | public only |
| `secrets/` | Gitignored local private keys and generated passphrases | local only |
| `config/chooser/applications.{html,csv,xlsx}` | Interactive catalog and machine/spreadsheet chooser assets | generated |
| `.github/workflows/` | CI (shell/python/secret/offline tests), core/profile builds, release assembly, hosted QEMU smoke | 5 workflows |
| `testbed/test-*.sh`, `testbed/*.py` | Offline tests (phase1, assemble, runtime) and QEMU direct/UEFI smoke harnesses | 128 / 129 / 101 / ~360 |
| `scripts/fetch-image.sh`, `scripts/fetch-stream-repo.sh` | Fetch/verify/reassemble or stream-verify GitHub release assets | 220 |
| `assets/wallpapers/default.svg`, `README.md` | Shared wallpaper folder consumed by all desktop/WM profiles | live |
| `runtime/`, `providers/`, `auto/`, `docs/research/` | Target-layout scaffolds (current helpers live under `config/includes.chroot/`) | scaffold |

## 3. Architecture Summary

Debian 13 live USB. Boot includes injected GRUB modes (Ephemeral/Persistent/
Snapshot/Rescue/Wipe) and IPv6/MAC overrides; `ai-boot-setup` writes
`/run/ai-pendrive/boot.env`, enforces IPv6 deny-by-default sysctls, and sets
NetworkManager MAC policy; static defaults ship in `config/includes.chroot/etc/`.
Persistence uses LUKS2 authenticated integrity + Btrfs (`ai-persistence` and
`make-persistence.sh`); dm-verity sidecars/MOK signing stay optional for local
signed builds. Runtime helpers implement vault, DNS, direct/airgap/Tor/VPN
egress wrappers, run/browser, mount, wallpaper, chooser, control, shells, VM
and compat wrappers. Non-core profiles layer QEMU/KVM/libvirt/OVMF/swtpm/SPICE;
`dev`/`android`/`desktop-*` add build tooling and Android SDK. See
`ARCHITECTURE.md` and `TOOLS-AND-APPLICATIONS.md`.
## 4. Database / Data Layer

No application database. Persistence is LUKS2 + Btrfs (`@`, `@home`, `@state`,
`@snapshots`; formatter and runtime helper exist, full ISO integration pending);
encrypted vault for credentials (OpenSSL AES-256, session material only under
`$XDG_RUNTIME_DIR`); dm-verity sidecars for rootfs when signed locally; VM disks
on user-mounted storage only.

## 5. Build State

- **Minimal core 0.1.0** published: `v0.1.0-core` direct ISO
  `ai-pendrive-0.1.0-core-amd64.iso` (963,864,576 B, SHA256
  `282bdf002b0f7834baf30c943a2d9ee930669ed44422f09381d00f8e75074842`),
  signed metadata verified; assembly run `52154907010`. Published ISO predates
  current runtime helpers and virtualization layers.
- Build env: `build-env/` pinned Debian snapshot `20261227T000000Z`, pinned base
  digest; shared container wrapper. All core/desktop/shared package names were
  validated against the pinned snapshot `Packages` indices (except currently
  unavailable `hyprland` in desktop-hyprland skeleton).
- Latest pushed commit `52f3b69`; Phase 1 helpers commit `7b2d211`; CI run
  `52387578682` passed. Local commit on main (not pushed): runtime helper suite,
  boot menu injection, shared virtualization/build/Android profile layers,
  `ai-vm` enhancements, docs/HTML/log updates; CI not yet run for it.
- Releases publish direct <=1900 MiB else chunks; local-only signing with
  `secrets/` backup to `gdrive-crypt:ai-pendrive/credentials/`.
- Local build host: Fedora 42 Qubes AppVM, 4 vCPU, 9 GiB RAM, no `/dev/kvm`,
  rootful podman, no `swtpm`; no partition/VM/USB writes performed.

## 6. Active Features

- Core docs/HTML, catalog/chooser, scaffold, backup/key tooling, release
  pipeline, streaming verified fetch, gdrive mirror, secret/path audits.
- Phase 1 helpers (verity, boot signing, persistence formatter) + assembly
  wiring + offline tests; boot-menu injection + `ai-boot-setup`.
- Runtime helpers: `ai-vault`, `ai-dns`, `ai-run`, `ai-net` (direct/airgap/tor/
  vpn minimal), `ai-mount`, `ai-wallpaper`, `ai-chooser`, `ai-control` Zenity/
  TUI subset, `ai-tray`, `ai-shell`, `ai-persistence`, `ai-stick`, `ai-boot-setup`,
  `ai-firstboot`, `ai-agent`, `ai-app`, `ai-browser`, `ai-share`, `ai-compat`,
  `ai-vm` (check/list/start/stop/manager/create/android), `ai-remote`.
- Snapshot-validated package layers: full desktop-xfce (incl. Xfce, apps,
  virtualization, build/Android tooling); shared virtualization for all
  non-core profiles; shared build/Android for dev/android/desktop-*; hook
  configures fish default, user groups, sudoers, service enable/disable.
- QEMU smoke: direct serial checks expanded (boot state, IPv6/DNS, airgap,
  LUKS2/Btrfs format/unlock/lock, profile package checks, virtualization/Android)
  and UEFI OCR; hosted runner KVM is required for acceptance. Offline helper
  tests: `test-phase1-helpers.sh`, `test-assemble-iso.sh`,
  `test-runtime-helpers.sh` (wired into CI).

## 7. Pending / In-Progress

1. Build/verify new ISO with runtime helpers + shared layers; signed local
   assembly, UKI/GRUB signing, MOK enrollment, non-SB reduced-assurance report.
2. Complete boot modes (snapshot/wipe/rescue behavior, signed overrides),
   `write-usb.sh`/`verify-release.sh` end-to-end.
3. Phase 2 remaining: vault auto-lock, vault-aware fish hooks, conditional
   `NODE_OPTIONS`, file-manager click/right-click mount integration, `ai-stick`
   verify/backup, Tailscale install/manual start.
4. Phase 3 egress: nftables/kill-switch namespaces, Proton/Riseup/WARP/Tor-over-
   VPN/VPN-over-Tor, provider DNS, leak-test QEMU validation.
5. Phase 4 desktop/GUI/tray/context menus, full chooser application, remaining
   apps/browsers/comms/remote desktop, per-egress browser isolation validation.
6. Phase 5 remaining: full `ai-vm` guest lifecycle/storage/GPU passthrough,
   NDK/AVD/emulator images (post-boot via Google SDK), Qubes builder notes,
   Gentoo catalyst/Portage notes, sample ecosystem builds.
7. Phase 6 QEMU/leak/build gates and hardware validation.

## 8. Known Issues

- Published `v0.1.0-core` is minimal, unsigned, predates runtime helpers and
  virtualization layers, and is not hardware-validated.
- Signed Secure Boot path wired in scripts but not built/booted end-to-end; no
  UKI creation yet; injected boot menu/overrides are not signed/enforced; hosted
  releases omit signatures/enforcement.
- Debian trixie snapshot lacks `hyprland` (desktop-hyprland skeleton currently
  unbuildable), Qubes packages (use isolated Qubes builder VM/container), and
  Android Emulator/NDK/modern platform images (install post-boot via Android
  Studio/`sdkmanager`); `mock`, `checkpatch`, `catalyst` also absent (documented
  isolated-builder procedures).
- Runtime helpers are minimal/partial: `ai-net` lacks nftables/kill-switch and
  full providers; `ai-vault` lacks auto-lock; `ai-control` lacks full pages/SNI
  tray/context menus; `ai-chooser` add creates desktop entry, not package install;
  `ai-share`/`ai-compat`/`ai-remote` are launcher/status wrappers; `ai-vm`
  `create` uses qemu:///session and user-supplied ISO (no GPU passthrough).
- Fish suggestions (conditional Node heap, vault key hook) not implemented.
- UEFI smoke OCR is a boot-text heuristic, not graphical/hardware test; hosted
  KVM requirement now enforced.

## 9. Connected Targets

- Build host: Debian 13 isolated VM/container (not connected). Local: Fedora 42
  Qubes AppVM, 4 vCPU, 9 GiB RAM, no `/dev/kvm`, rootful podman, no `swtpm`.
- Emulator/test: host qemu-system-x86_64 present (TCG only); hosted QEMU smoke
  on `ubuntu-24.04` runners requiring KVM (verified run `52191057618`).
- Physical USB/device: none attached or written. Remote Mac: none configured.

## 10. Last Updated

2026-12-29T05:05:00+05:30 — build agent (runtime helpers, boot menu, shared virtualization/build/Android layers, ai-vm, docs/tests)
