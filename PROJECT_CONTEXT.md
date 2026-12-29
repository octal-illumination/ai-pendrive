<!-- HTML sibling: regenerate ONLY via the workspace docs generator script — Rule 18c left-aligned CSS. Never hand-roll pandoc. -->
# Portable AI Workstation USB — Project Context

> **Note:** All documentation and code in this project are purely AI-generated.

## 1. Project Overview

Portable AI workstation on a signed, encrypted Debian 13 live USB: secure-by-default boot, encrypted Btrfs persistence, fail-closed per-egress networking, GUI-first control with TUI fallback, universal storage, Pi/OpenCode runtimes, browsers, dev toolchains, portable VMs/Android/SDK, Windows compatibility, Linux/BSD/Debian/RPM build tooling, pre-build HTML software selection, and a dual-mode USB that can run live or be installed as an updateable full system with bounded logs. Platform: Debian GNU/Linux x86_64; public GitHub repo.

## 2. Key File Map

| Path | Responsibility | Approx lines |
|---|---|---:|
| `ARCHITECTURE.md` | Design: components, boot/signing, release, storage, egress/DNS, runtime, apps, VMs, repos, selection, kernel verification, installed USB | 1290 |
| `SPECIFICATION.md` | Requirements, decisions, upstream rules, standards, gates, lessons (LL-001..LL-032) | 660 |
| `HANDBOOK.md` | Current/planned user/developer interface, build/release/storage/virtualization/repo/selection/kernel guidance | 650 |
| `TOOLS-AND-APPLICATIONS.md` | Categorized planned/current GUI/TUI app and tool catalog | 228 |
| `ROADMAP.md` | Implementation phases, completion criteria, acceptance gates | 198 |
| `build-env/`, `config/apt/apt.conf` | Pinned Debian 13 build container, snapshot timestamp/sources, expiry override | 4 files |
| `scripts/build/run-in-build-env.sh`, `build-rootfs.sh`, `build-component.sh` | Pinned container wrapper; live-build rootfs/core builder + hardware layer + software selection + Hyprland backports + live-installer | 47 / 94 / 30 |
| `scripts/build/assemble-iso.sh`, `inject-boot-menu.py`, `resolve-selection.py` | Hybrid ISO assembly; verity/MOK/signing; GRUB boot-mode/override injection; selection resolver | 115 / 90 / 94 |
| `config/chooser/software-catalog.json`, `software-groups.html`, `scripts/generate-software-chooser.py` | Pre-build groups/categories checkbox UI and JSON catalog generator | 783 / 126 / 146 |
| `config/software-selection.json` | Default selected option ids processed by build-rootfs; user edits via Save from HTML | 44 |
| `config/includes.chroot/usr/local/bin/ai-*`, `usr/lib/ai-pendrive/{common,repo-common,check-kernel-config}.sh`, `etc/` | Runtime helpers (vault, dns, net, run, browser, mount, wallpaper, chooser, persistence, vm, control, tray, repo, storage, installer) + static sysctl/NM/DNS/lightdm/sudoers/units/autostart/logrotate/journald/tmpfiles/initramfs configs | 40+ files |
| `config/hooks/live/0100-ai-defaults.hook.chroot`, `0150-ai-selection.hook.chroot`, `0200-ai-kernel-check.hook.chroot` | Build hooks: fish/defaults/services (presence-guarded unit enable/disable), strip build backports, extract checkpatch, enable selected repos, validate kernel config manifest | 65 / 12 / 12 |
| `config/includes.chroot/usr/share/ai-pendrive/repos/` | Optional repo profiles/README/Containerfiles: Debian backports, Qubes domU, Google Android SDK, Fedora mock, Gentoo catalyst, kernel-checkpatch | 9 files |
| `config/includes.chroot/usr/share/ai-pendrive/kernel/required-config.txt`, `usr/share/keyrings/ai-qubes-os.gpg` | Required Debian kernel CONFIG manifest (130 options); official Qubes OS 4.3 domU signing key (fingerprint `1B49..C804`) | 130 lines + key |
| `config/includes.chroot/usr/local/bin/{ai-repo,ai-checkpatch,ai-mock,ai-catalyst,ai-storage}`, `usr/lib/ai-pendrive/repo-common.sh` | Optional repo manager (`list/show/status/enable/disable`, risk confirmation, state/signed sources), checkpatch/mock/Catalyst wrappers, storage/log check+prune | 143 / 15 / 21 / 21 / 56 / 63 |
| `profiles/shared/{hardware-support,virtualization,live-build-tooling,android-dev}.list.chroot` | Shared layers appended to all/non-core profiles: full firmware/microcode/storage/VPN/perl/installer/Podman; QEMU/KVM/libvirt; build tooling; Android SDK | 36 / 69 / 51 / 21 |
| `profiles/desktop-hyprland/packages.list.chroot`, `profiles/desktop-xfce/packages.list.chroot` | Hyprland profile (official Debian backports via `--backports true`); full workstation legacy profile list (170 packages) | 12 / 175 |
| `config/signing/`, `config/mok/`, `secrets/` | Public MOK cert/der, Ed25519 release pubkey, manifest/enrollment text; gitignored local private keys/passphrases | public / local only |
| `config/chooser/applications.{html,csv,xlsx}` | Interactive app catalog and machine/spreadsheet chooser assets | generated |
| `.github/workflows/` | CI validate; tag/dispatch/repository_dispatch builds for core/profiles/assemble/QEMU smoke | 5 workflows |
| `testbed/test-{phase1-helpers,assemble-iso,runtime-helpers,repo-tools,selection-and-kernel}.sh`, `test-qemu-checks.py` | Offline tests wired into CI | 128 / 129 / 129 / 144 / 83 / 33 |
| `scripts/fetch-image.sh`, `scripts/fetch-stream-repo.sh` | Fetch/verify/reassemble or stream-verify GitHub release assets | 220 |
| `assets/wallpapers/default.svg`, `README.md` | Shared wallpaper folder consumed by all desktop/WM profiles | live |
| `runtime/`, `providers/`, `auto/`, `docs/research/` | Target-layout scaffolds (current helpers live under `config/includes.chroot/`) | scaffold |

## 3. Architecture Summary

Debian 13 live USB. Boot includes injected GRUB modes (Ephemeral/Persistent/Snapshot/Rescue/Wipe) and IPv6/MAC overrides; `ai-boot-setup` writes `/run/ai-pendrive/boot.env`, detects installed mode when `boot=live` is absent, enforces IPv6 deny-by-default sysctls, and sets NetworkManager MAC policy. Persistence uses LUKS2 authenticated integrity + Btrfs (`ai-persistence`/`make-persistence.sh`); dm-verity sidecars/MOK signing optional for local signed builds. Runtime helpers implement vault, DNS, egress wrappers, mount, wallpaper, chooser, control, storage, VM/compat, optional repo manager, and wrappers. All profiles append `hardware-support` (firmware/microcode/storage/VPN/perl/installer/Podman); non-core profiles use `software-selection.json` via `resolve-selection.py` or legacy profile/shared lists. `build-rootfs.sh` uses `--debian-installer live` for installed-USB mode. Kernel config manifest is verified at build by hook; bounded journald/logrotate/tmpfiles/`ai-storage` rules apply to live and installed systems. See `ARCHITECTURE.md` Sections 10.5-10.7 and `TOOLS-AND-APPLICATIONS.md`.

## 4. Database / Data Layer

No application database. Persistence is LUKS2 + Btrfs (`@`, `@home`, `@state`, `@snapshots`; formatter and runtime helper exist, full ISO integration pending); encrypted vault for credentials (OpenSSL AES-256, session material only under `$XDG_RUNTIME_DIR`); dm-verity sidecars for rootfs when signed locally; VM disks on user-mounted storage only; installed USB mode uses normal writable root + apt.

## 5. Build State

- **Minimal core 0.1.0** published: `v0.1.0-core` direct ISO (963,864,576 B, SHA256 `282bdf002b0f7834baf30c943a2d9ee930669ed44422f09381d00f8e75074842`), signed metadata verified; assembly run `52154907010`. Published ISO predates current runtime/repo/selection/kernel/installed-USB layers.
- Build env: `build-env/` pinned Debian snapshot `20261227T000000Z`, pinned base digest; shared container wrapper. Core/desktop/shared package names and software catalog packages were validated against pinned snapshot main + backports (except `rpmdevtools`, removed); `hyprland` `0.55.2+ds-1~bpo13+1`/`xdg-desktop-portal-hyprland`/`hyprpaper` in backports. Required kernel options (130) validated against Debian 6.12.117 config; build hook rechecks in image.
- Software selection default (`config/software-selection.json`, 38 options) resolves to 196 packages + repos `kernel-checkpatch`, `fedora-mock`; `software-groups.html` has 47 options across 5 groups/14 categories; `hyprland` option requests `debian-backports` (passes `--backports true`).
- Dual-mode USB: `--debian-installer live` + `debian-installer-launcher`/`ai-stick install-usb`/desktop entry; journald 256M/7d, logrotate 25M/3, tmpfiles, `ai-storage`. `ai-boot-setup` mode installed detection covered by offline tests.
- `v0.2.0-core` and `v0.2.0-desktop-xfce` components/ISO exist but predate the boot-setup/QEMU-check fixes; do not treat `v0.2.0` as acceptance-passed. QEMU smoke run `52517874958` booted the ISO in direct and UEFI modes; UEFI screenshots were nonblank (XFCE desktop), while boot/OCR/direct-check bugs are now fixed.
- Latest fixes committed and pushed as `9f6efe5` (`build: fix boot-setup unit enablement and QEMU smoke checks`); GitHub Actions CI run `52549961591` completed success. Fixes: `0100-ai-defaults` enables required units iff present (optional lightdm), fails build on missing baseline units, disables libvirt services/sockets when present; `systemd-resolved` added to core package baseline; QEMU `_block` matches double-underscore markers; UEFI OCR accepts rendered desktop/user markers; `test-qemu-checks.py` added to CI.
- Next: cloud rebuild as `0.2.1` (core + desktop-xfce), assemble ISO, rerun KVM QEMU smoke mode `all`. Local build host has no `/dev/kvm`; no destructive/USB actions.
- Local build host: Fedora 42 Qubes AppVM, 4 vCPU, 9 GiB RAM, no `/dev/kvm`, rootful podman, no `swtpm`; no partition/VM/USB writes performed.

## 6. Active Features

- Core docs/HTML, application catalog/chooser, release/fetch/gdrive/signing/backup tooling, secret/path audits.
- Phase 1 helpers (verity, boot signing, persistence formatter) + assembly wiring; boot-menu injection + `ai-boot-setup` (installed-mode detection added).
- Runtime helpers: `ai-vault`, `ai-dns`, `ai-run`, `ai-net` minimal, `ai-mount`, `ai-wallpaper`, `ai-chooser`, `ai-control` (repos/storage/install-to-USB GUI+TUI entries), `ai-tray`, `ai-shell`, `ai-persistence`, `ai-stick` (+install-usb), `ai-firstboot`, `ai-agent`, `ai-app`, `ai-browser`, `ai-share`, `ai-compat`, `ai-vm` (Android SDK path), `ai-remote`, `ai-repo`, `ai-checkpatch`, `ai-mock`, `ai-catalyst`, `ai-storage`.
- Optional repos: Debian backports enabled by default; Qubes OS 4.3 domU (official key verified), Google cmdline-tools (SHA-1), Fedora mock (digest-pinned), Gentoo Catalyst (digest-pinned), kernel checkpatch (disabled by default, prerequisites fail-fast); repo enable/selection only configures source/state unless Google SDK selected in pre-build JSON (downloads cmdline-tools); high/medium risk confirmation.
- Software selection: `software-catalog.json` -> `software-groups.html` -> `software-selection.json` -> `resolve-selection.py` -> live-build packages/repos; `0150-ai-selection` hook enables selected repos after package install/checkpatch extraction; default selection includes full Xfce/agentic workstation set, all QEMU checks packages, python/node/etc.
- Kernel/hardware: `required-config.txt` 130 options checked by `check-kernel-config.sh` + `0200-ai-kernel-check` hook; `MODULES=most` initramfs conf; shared `hardware-support` layer appended to every profile including core (firmware, microcode, cryptsetup-initramfs, ntfs-3g/exfatprogs/FUSE/LVM/mdadm, WireGuard/OpenVPN, perl, debian-installer-launcher, Podman/Buildah/Skopeo/Distrobox/rootless stack).
- Installed USB/log limits: live-build `--debian-installer live`, launcher/desktop/`ai-stick install-usb`; journald/logrotate/tmpfiles caps; `ai-storage status|check|prune`; `ai-boot-setup` installed mode; normal apt updates in installed mode.
- Workflows now support `repository_dispatch` events `build-core`, `build-profiles`, `assemble-release` (qemu-smoke already supported) in addition to workflow_dispatch/tags for cloud build/smoke.
- Offline tests: `test-phase1-helpers.sh`, `test-assemble-iso.sh`, `test-runtime-helpers.sh`, `test-repo-tools.sh`, `test-selection-and-kernel.sh` (all wired into CI).

## 7. Pending / In-Progress

1. Commit/push this fix set; wait CI success; re-run `qemu-smoke` for `v0.2.0-desktop-xfce` mode `all` via `repository_dispatch` and confirm direct + UEFI pass (including boot.env, airgap, LUKS2/Btrfs persistence, OCR desktop markers).
2. Rebuild core and desktop-xfce components + ISO if the hook/package fix changes them (old ISO lacks guaranteed systemd-resolved/boot setup; cloud builds required before release claims).
3. Validate built ISO: installed-USB installer boot entry/launcher, kernel config hook, hardware layer, selection packages/repos, bounded logs; fix any failures.
4. Continue remaining Roadmap phases (signed boot/UKI/MOK end-to-end, non-SB report, write-usb/verify-release, persistence GUI, netns/nftables, full GUI/tray/apps, Android/container end-to-end builds, physical hardware validation).

## 8. Known Issues

- Published `v0.1.0-core` is minimal, unsigned, old, not hardware-validated. `v0.2.0-desktop-xfce` ISO boots in QEMU direct + UEFI (desktop rendered) but full acceptance smoke has not passed yet: boot setup/airgap/persistence checks were fixed in this commit and need a fresh KVM smoke run; existing ISO was built before the systemd-resolved/core hook fix so a rebuild is needed for release validation.
- Signed Secure Boot path wired but not built/booted end-to-end; no UKI; custom boot overrides not signed/enforced; installed-USB Secure Boot/MOK enrollment not automated.
- Installed-USB mode via Debian live-installer is not yet exercised in cloud build/QEMU; requires separate target USB/disk (cannot install onto running live USB); apt source behavior and installer boot menu need verification after build.
- Mock/Catalyst containers rootless `--privileged` loop/mount behavior not validated in real VM; Qubes domU requires Xen/Qubes host; Google cmdline-tools selection downloads proprietary software and still needs runtime license acceptance; Waydroid/binderfs not covered by stock Debian kernel.
- Runtime helpers remain partial: `ai-net` lacks nftables/kill-switch and full providers; `ai-vault` lacks auto-lock; `ai-control` not full page set/tray/context menus; `ai-chooser add` creates desktop entry not package install; `ai-vm create` uses qemu:///session user ISO (no GPU passthrough).
- Fish suggestions (conditional Node heap, vault key hook) not implemented; UEFI smoke OCR validates rendered text (login/desktop markers) rather than a cryptographic boot attestation.

## 9. Connected Targets

- Build host: Debian 13 isolated VM/container (not connected). Local: Fedora 42 Qubes AppVM, 4 vCPU, 9 GiB RAM, no `/dev/kvm`, rootful podman, no `swtpm`.
- Emulator/test: host qemu-system-x86_64 present (TCG only); hosted QEMU smoke on `ubuntu-24.04` runners requiring KVM (old run `52191057618` verified on `e6ccb15`).
- Physical USB/device: none attached or written. Remote Mac: none configured.

## 10. Last Updated

2026-12-29T20:52:28+05:30 — build agent (pushed 9f6efe5, CI 52549961591 passed; next cloud rebuild 0.2.1 + assemble + KVM smoke)
