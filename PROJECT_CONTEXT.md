<!-- HTML sibling: regenerate ONLY via the workspace docs generator script — Rule 18c left-aligned CSS. Never hand-roll pandoc. -->
# Portable AI Workstation USB — Project Context

> **Note:** All documentation and code in this project are purely AI-generated.

## 1. Project Overview

Portable AI workstation on a signed, encrypted Debian 13 live USB: secure-by-default boot, encrypted Btrfs persistence, fail-closed per-egress networking, GUI-first control with TUI fallback, universal storage, Pi/OpenCode runtimes, browsers, dev toolchains, portable VMs/Android/SDK, Windows compatibility, and Linux/BSD/Debian/RPM build tooling. Platform: Debian GNU/Linux x86_64; public GitHub repo.

## 2. Key File Map

| Path | Responsibility | Approx lines |
|---|---|---:|
| `ARCHITECTURE.md` | Design: components, boot/signing, release, storage, egress/DNS, runtime, apps, VMs, optional repos, helper status | 1181 |
| `SPECIFICATION.md` | Requirements, decisions, upstream rules, standards, gates, lessons (LL-001..LL-029) | 598 |
| `HANDBOOK.md` | Current/planned user/developer interface, build/release/storage/virtualization/repo guidance | 592 |
| `TOOLS-AND-APPLICATIONS.md` | Categorized planned/current GUI/TUI app and tool catalog | 222 |
| `ROADMAP.md` | Implementation phases, completion criteria, acceptance gates | 191 |
| `build-env/`, `config/apt/apt.conf` | Pinned Debian 13 build container, snapshot timestamp/sources, expiry override | 4 files |
| `scripts/build/run-in-build-env.sh`, `build-rootfs.sh` | Pinned container wrapper; live-build rootfs/core builder + shared profile append + Hyprland backports flag | 47 / 78 |
| `scripts/build/assemble-iso.sh`, `inject-boot-menu.py` | Hybrid ISO assembly; verity/MOK/signing; GRUB boot-mode/override menu injection | 115 / 90 |
| `config/includes.chroot/usr/local/bin/ai-*`, `usr/lib/ai-pendrive/common.sh`, `etc/` | Runtime helpers (vault, dns, net, run, browser, mount, wallpaper, chooser, persistence, vm, control, tray) + static sysctl/NM/DNS/lightdm/sudoers/units/autostart | 32 files |
| `config/hooks/live/0100-ai-defaults.hook.chroot` | Build hook: fish default/config, user groups, sudoers mode, service enable/disable, strip build-only backports, extract checkpatch helpers | 48 |
| `config/includes.chroot/usr/share/ai-pendrive/repos/` | Optional repo profiles/README/Containerfiles: Debian backports, Qubes domU, Google Android SDK, Fedora mock, Gentoo catalyst, kernel-checkpatch | 9 files |
| `config/includes.chroot/usr/lib/ai-pendrive/repo-common.sh`, `usr/local/bin/{ai-repo,ai-checkpatch,ai-mock,ai-catalyst}` | Optional repo manager (`list/show/status/enable/disable`, state/signed apt sources, risk confirmation), checkpatch wrapper, Fedora mock/Gentoo Catalyst Podman wrappers | 51 / 148 / 15 / 21 / 21 |
| `config/includes.chroot/usr/share/keyrings/ai-qubes-os.gpg`, `etc/apt/sources.list.d/ai-repo-debian-backports.sources` | Official Qubes OS 4.3 domU signing key (dearmored, fingerprint `1B49..C804`); default official Debian backports source | key + 7 lines |
| `profiles/shared/{virtualization,live-build-tooling,android-dev}.list.chroot` | Shared layers appended to non-core profiles (QEMU/KVM/libvirt/OVMF/swtpm/SPICE + container tools, build tooling + perl, Android SDK) | 69 / 51 / 21 |
| `profiles/desktop-hyprland/packages.list.chroot` | Hyprland profile (official Debian backports via `--backports true`); includes portal/paper/xwayland | 12 |
| `profiles/desktop-xfce/packages.list.chroot` | Full workstation desktop package list (170 packages, snapshot-validated) | 175 |
| `config/signing/`, `config/mok/`, `secrets/` | Public MOK cert/der, Ed25519 release pubkey, manifest/enrollment text; gitignored local private keys/passphrases | public / local only |
| `config/chooser/applications.{html,csv,xlsx}` | Interactive catalog and machine/spreadsheet chooser assets | generated |
| `.github/workflows/` | CI (shell/python/secret/offline tests), core/profile builds, release assembly, hosted QEMU smoke | 5 workflows |
| `testbed/test-*.sh`, `testbed/*.py` | Offline tests (phase1, assemble, runtime, repo-tools) and QEMU direct/UEFI smoke harnesses | 128 / 129 / 101 / 143 / ~360 |
| `scripts/fetch-image.sh`, `scripts/fetch-stream-repo.sh` | Fetch/verify/reassemble or stream-verify GitHub release assets | 220 |
| `assets/wallpapers/default.svg`, `README.md` | Shared wallpaper folder consumed by all desktop/WM profiles | live |
| `runtime/`, `providers/`, `auto/`, `docs/research/` | Target-layout scaffolds (current helpers live under `config/includes.chroot/`) | scaffold |

## 3. Architecture Summary

Debian 13 live USB. Boot includes injected GRUB modes (Ephemeral/Persistent/Snapshot/Rescue/Wipe) and IPv6/MAC overrides; `ai-boot-setup` writes `/run/ai-pendrive/boot.env`, enforces IPv6 deny-by-default sysctls, and sets NetworkManager MAC policy; static defaults ship in `config/includes.chroot/etc/`. Persistence uses LUKS2 authenticated integrity + Btrfs (`ai-persistence` and `make-persistence.sh`); dm-verity sidecars/MOK signing stay optional for local signed builds. Runtime helpers implement vault, DNS, direct/airgap/Tor/VPN egress wrappers, run/browser, mount, wallpaper, chooser, control, shells, VM and compat wrappers, plus `ai-repo` optional repository manager and `ai-checkpatch`/`ai-mock`/`ai-catalyst` wrappers. Non-core profiles layer QEMU/KVM/libvirt/OVMF/swtpm/SPICE plus Podman/Distrobox/Buildah; `dev`/`android`/`desktop-*` add build tooling and Android SDK; `desktop-hyprland` builds with official Debian `trixie-backports`. See `ARCHITECTURE.md` Section 10.5 and `TOOLS-AND-APPLICATIONS.md`.

## 4. Database / Data Layer

No application database. Persistence is LUKS2 + Btrfs (`@`, `@home`, `@state`, `@snapshots`; formatter and runtime helper exist, full ISO integration pending); encrypted vault for credentials (OpenSSL AES-256, session material only under `$XDG_RUNTIME_DIR`); dm-verity sidecars for rootfs when signed locally; VM disks on user-mounted storage only.

## 5. Build State

- **Minimal core 0.1.0** published: `v0.1.0-core` direct ISO `ai-pendrive-0.1.0-core-amd64.iso` (963,864,576 B, SHA256 `282bdf002b0f7834baf30c943a2d9ee930669ed44422f09381d00f8e75074842`), signed metadata verified; assembly run `52154907010`. Published ISO predates current runtime helpers and virtualization layers.
- Build env: `build-env/` pinned Debian snapshot `20261227T000000Z`, pinned base digest; shared container wrapper. Core/desktop/shared package names were validated against the pinned snapshot `Packages` indices; `hyprland` `0.55.2+ds-1~bpo13+1`, `xdg-desktop-portal-hyprland`, and `hyprpaper` are present in the snapshot's `trixie-backports` suite and `desktop-hyprland` now passes `--backports true`. Optional official repositories are integrated via `ai-repo` profiles: Debian backports + kernel-checkpatch enabled by default; Qubes OS 4.3 domU, Google Android cmdline-tools, Fedora 44 mock, and Gentoo stage3 Catalyst disabled by default with explicit risk confirmation.
- Remote `origin/main` at `52f3b69`; local commits `3df35e9` (runtime helpers/boot menu/shared virtualization+Android layers), `fcb84c4` (build-env log sync), and current `ai-repo`/repo-integration/docs/tests commit are local and pending push + CI.
- Releases publish direct <=1900 MiB else chunks; local-only signing with `secrets/` backup to `gdrive-crypt:ai-pendrive/credentials/`.
- Local build host: Fedora 42 Qubes AppVM, 4 vCPU, 9 GiB RAM, no `/dev/kvm`, rootful podman, no `swtpm`; no partition/VM/USB writes performed.

## 6. Active Features

- Core docs/HTML, catalog/chooser, scaffold, backup/key tooling, release pipeline, streaming verified fetch, gdrive mirror, secret/path audits.
- Phase 1 helpers (verity, boot signing, persistence formatter) + assembly wiring + offline tests; boot-menu injection + `ai-boot-setup`.
- Runtime helpers: `ai-vault`, `ai-dns`, `ai-run`, `ai-net` (direct/airgap/tor/vpn minimal), `ai-mount`, `ai-wallpaper`, `ai-chooser`, `ai-control` Zenity/TUI subset (incl. software repositories), `ai-tray`, `ai-shell`, `ai-persistence`, `ai-stick`, `ai-boot-setup`, `ai-firstboot`, `ai-agent`, `ai-app`, `ai-browser`, `ai-share`, `ai-compat`, `ai-vm` (check/list/start/stop/manager/create/android searching `/opt/ai/tools/android-sdk`), `ai-remote`, `ai-repo` (list/show/status/enable/disable with risk confirmation), `ai-checkpatch`, `ai-mock`, `ai-catalyst`.
- Optional repositories: official Debian `trixie-backports` enabled by default (Hyprland + matching libhypr*, `desktop-hyprland --backports true`); builtin checkpatch extracted at build from Debian `linux-source`; disabled-by-default Qubes OS 4.3 domU apt repo (official key `ai-qubes-os.gpg`, fingerprint `1B496066C096FE93D4CF0A6E720415900AB8C804`), Google Android cmdline-tools (SHA-1 pinned), Fedora mock container, and Gentoo Catalyst container; repo README prints provenance/risks; enabling never installs packages; high/medium risk requires confirmation; disabling keeps packages/files.
- Snapshot-validated package layers: full desktop-xfce (incl. Xfce, apps, virtualization, build/Android tooling); shared virtualization for all non-core profiles (incl. podman/buildah/skopeo/distrobox/bubblewrap/slirp4netns/rootlesskit/fuse-overlayfs/uidmap/catatonit); shared build/Android for dev/android/desktop-* (perl added for checkpatch); hook configures fish default, user groups, sudoers, service enable/disable, strips build-only backports entries, extracts checkpatch. `desktop-hyprland` uses official Debian backports.
- QEMU smoke: direct serial checks expanded (boot state, IPv6/DNS, airgap, LUKS2/Btrfs format/unlock/lock, profile package checks, virtualization/Android) and UEFI OCR; hosted runner KVM is required for acceptance. Offline tests: `test-phase1-helpers.sh`, `test-assemble-iso.sh`, `test-runtime-helpers.sh`, `test-repo-tools.sh` (wired into CI).

## 7. Pending / In-Progress

1. Build/verify new ISO with runtime helpers + shared layers; signed local assembly, UKI/GRUB signing, MOK enrollment, non-SB reduced-assurance report.
2. Complete boot modes (snapshot/wipe/rescue behavior, signed overrides), `write-usb.sh`/`verify-release.sh` end-to-end.
3. Phase 2 remaining: vault auto-lock, vault-aware fish hooks, conditional `NODE_OPTIONS`, file-manager click/right-click mount integration, `ai-stick` verify/backup, Tailscale install/manual start.
4. Phase 3 egress: nftables/kill-switch namespaces, Proton/Riseup/WARP/Tor-over-VPN/VPN-over-Tor, provider DNS, leak-test QEMU validation.
5. Phase 4 desktop/GUI/tray/context menus, full chooser application, remaining apps/browsers/comms/remote desktop, per-egress browser isolation validation.
6. Phase 5 remaining: full `ai-vm` guest lifecycle/storage/GPU passthrough, post-enable Google SDK license acceptance + explicit NDK/AVD/emulator/system image installs, Qubes template/builder VM validation, Fedora mock/Gentoo Catalyst sample builds, and sample ecosystem builds.
7. Phase 6 QEMU/leak/build gates and hardware validation.

## 8. Known Issues

- Published `v0.1.0-core` is minimal, unsigned, predates runtime helpers and virtualization layers, and is not hardware-validated.
- Signed Secure Boot path wired in scripts but not built/booted end-to-end; no UKI creation yet; injected boot menu/overrides are not signed/enforced; hosted releases omit signatures/enforcement.
- Pinned trixie snapshot main lacks Hyprland, Qubes packages, Google Android Emulator/NDK/platforms, `mock`, `catalyst`, and `checkpatch` package. New `ai-repo` profiles integrate official sources (backports + checkpatch enabled; Qubes domU/Google SDK/Fedora mock/Gentoo Catalyst disabled with confirmations) but the latest ISO with these layers has not yet been built/booted/CI-tested; runtime network availability, Google license acceptance, large downloads, and isolated VM use for untrusted RPM/Gentoo builds remain operational caveats.
- Runtime helpers are minimal/partial: `ai-net` lacks nftables/kill-switch and full providers; `ai-vault` lacks auto-lock; `ai-control` lacks full pages/SNI tray/context menus; `ai-chooser` add creates desktop entry, not package install; `ai-share`/`ai-compat`/`ai-remote` are launcher/status wrappers; `ai-vm` `create` uses qemu:///session and user-supplied ISO (no GPU passthrough).
- Fish suggestions (conditional Node heap, vault key hook) not implemented.
- UEFI smoke OCR is a boot-text heuristic, not graphical/hardware test; hosted KVM requirement now enforced.

## 9. Connected Targets

- Build host: Debian 13 isolated VM/container (not connected). Local: Fedora 42 Qubes AppVM, 4 vCPU, 9 GiB RAM, no `/dev/kvm`, rootful podman, no `swtpm`.
- Emulator/test: host qemu-system-x86_64 present (TCG only); hosted QEMU smoke on `ubuntu-24.04` runners requiring KVM (verified run `52191057618`).
- Physical USB/device: none attached or written. Remote Mac: none configured.

## 10. Last Updated

2026-12-29T06:15:00+05:30 — build agent (optional repository profiles: Debian backports/Hyprland, Qubes domU key+repo, Google Android SDK, Fedora mock, Gentoo catalyst, checkpatch wrapper, ai-control GUI/TUI, tests/docs)
