<!-- HTML sibling: regenerate ONLY via the workspace docs generator script — Rule 18c left-aligned CSS. Never hand-roll pandoc. -->
# Portable AI Workstation USB — Project Context

> **Note:** All documentation and code in this project are purely AI-generated.

## 1. Project Overview

Portable AI workstation on a signed, encrypted Debian 13 live USB: secure-by-default boot, encrypted Btrfs persistence, fail-closed per-egress networking, GUI-first control with TUI fallback, universal storage, Pi/OpenCode runtimes, browsers, dev toolchains, portable VMs/Android/SDK, Windows compatibility, Linux/BSD/Debian/RPM build tooling, pre-build HTML software selection, and a dual-mode USB that can run live or be installed as an updateable full system with bounded logs. Platform: Debian GNU/Linux x86_64; public GitHub repo.

## 2. Key File Map

| Path | Responsibility | Approx lines |
|---|---|---:|
| `ARCHITECTURE.md` | Design: components, boot/signing, release, storage, egress/DNS, runtime, apps, VMs, repos, selection, kernel verification, installed USB | 1330 |
| `SPECIFICATION.md` | Requirements, decisions, upstream rules, standards, gates, lessons (LL-001..LL-034) | 720 |
| `HANDBOOK.md` | Current/planned user/developer interface, build/release/storage/virtualization/repo/selection/kernel guidance | 690 |
| `TOOLS-AND-APPLICATIONS.md` | Categorized planned/current GUI/TUI app and tool catalog | 228 |
| `ROADMAP.md` | Implementation phases, completion criteria, acceptance gates | 198 |
| `build-env/`, `config/apt/apt.conf` | Pinned Debian 13 build container, snapshot timestamp/sources, expiry override | 4 files |
| `scripts/build/run-in-build-env.sh`, `build-rootfs.sh`, `build-component.sh` | Pinned container wrapper; live-build rootfs/core builder + hardware layer + software selection + Hyprland backports + live-installer | 47 / 94 / 30 |
| `scripts/build/assemble-iso.sh`, `inject-boot-menu.py`, `boot_profiles.py`, `make-uki.sh`, `resolve-selection.py` | Hybrid ISO assembly; shim/GRUB check; per-profile UKIs + signed cmdlines/overrides; selection resolver | 144 / 131 / 103 / 46 / 94 |
| `scripts/build/partition-usb.sh`, `make-persistence.sh`, `make-verity.sh`, `sign-boot.sh` | GPT persistence partition + LUKS2 authenticated integrity/Btrfs; dm-verity sidecars; MOK PE signing | 66 / 98 / 68 / 91 |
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
| `testbed/test-{phase1,phase2,phase3,phase4,phase5}-helpers.sh`, `test-{assemble-iso,runtime-helpers,repo-tools,selection-and-kernel}.sh`, `test-qemu-checks.py` | Offline tests wired into CI (UKI/verity/signing, vault/storage, DNS/egress, desktop/control, chooser/compat/sharing/VM, repo, selection, QEMU checks) | CI-wired |
| `scripts/fetch-image.sh`, `scripts/fetch-stream-repo.sh`, `scripts/verify-release.sh`, `scripts/write-usb.sh` | Fetch/verify/reassemble or stream-verify release assets; metadata signature/hash/size verification; safe USB write (+optional persistence partition) | 220 / 65 / 67 / 77 |
| `assets/wallpapers/default.svg`, `README.md` | Shared wallpaper folder consumed by all desktop/WM profiles | live |
| `runtime/`, `providers/`, `auto/`, `docs/research/` | Target-layout scaffolds (current helpers live under `config/includes.chroot/`) | scaffold |

## 3. Architecture Summary

Debian 13 live USB. Assembly verifies the staged shim (`bootx64.efi`) + GRUB (`grubx64.efi`) chain, builds dm-verity sidecars, and creates 8 per-profile UKIs (`make-uki.sh`/`ukify` + `systemd-boot-efi`) inserted as GRUB `chainloader` menu entries for Ephemeral/Persistent/Snapshot/Rescue/Wipe and IPv6/Stable MAC/Permanent MAC overrides. UKI command lines embed `dm-verity-root-hash=filesystem.squashfs:<hash>`; signed builds sign only the UKIs with the project MOK key (leaving `/live/vmlinuz` unsigned so Secure Boot must use UKIs), add `dm-verity-enforce-roothash-signature`, sign override tokens as `ai.sig.*`, and ship `/live/mok/` plus `/etc/ai-pendrive/` DER/enrollment text. Runtime `ai-boot-setup` verifies overrides against the embedded certificate (unsigned/mismatched fail closed), writes `/run/ai-pendrive/boot.env`, reports Secure Boot/dm-verity assurance, enforces IPv6/MAC policy, masks Rescue services, and records non-destructive Wipe requests. Persistence uses LUKS2 authenticated integrity + Btrfs (`ai-persistence`/`make-persistence.sh`); `partition-usb.sh` appends GPT partition 2 type 8309 after the ISO hybrid partition and `write-usb.sh --with-persistence` wires it. Runtime helpers implement vault, DNS, egress wrappers, mount, wallpaper, chooser, control, storage, VM/compat, optional repo manager, and wrappers. All profiles append `hardware-support`; non-core profiles use `software-selection.json` via `resolve-selection.py` or legacy lists. `build-rootfs.sh` uses `--debian-installer live`; kernel config manifest (including dm-verity secondary-keyring/MOK options) is verified at build; bounded journald/logrotate/tmpfiles/`ai-storage` rules apply. See `ARCHITECTURE.md` and `TOOLS-AND-APPLICATIONS.md`.

## 4. Database / Data Layer

No application database. Persistence is LUKS2 + Btrfs (`@`, `@home`, `@state`, `@snapshots`; formatter/runtime helper plus GPT partition writer are wired into `write-usb.sh`, with end-to-end ISO/QEMU validation pending); encrypted vault for credentials (OpenSSL AES-256, session material only under `$XDG_RUNTIME_DIR`); dm-verity sidecars for rootfs when signed locally; VM disks on user-mounted storage only; installed USB mode uses normal writable root + apt.

## 5. Build State

- **Phase 1 implementation complete (2026-12-30)**: signed UKI assembly (`make-uki.sh`, `boot_profiles.py`, updated `inject-boot-menu.py`/`assemble-iso.sh`), shim/GRUB presence gate, root-hash enforcement in signed UKI cmdlines, MOK DER/enrollment media in rootfs, `partition-usb.sh` + `write-usb.sh --with-persistence`, interactive/flags write confirmation, release size+hash verification, and expanded offline tests. Hosted build tooling now installs `systemd-ukify`, `systemd-boot-efi`, and `gdisk`; core packages include `mokutil`/`efibootmgr`. Commit `d6f1e66` passed GitHub Actions CI run `52727202572`.
- **Latest smoke-validated image `v0.2.3-desktop-xfce`**: built from HEAD `3fd4858`, hosted component runs `52732534671` (core) and `52732538602` (desktop-xfce), ISO assembly run `52740162168`, signed metadata published public; hosted KVM QEMU smoke run `52742146236` passed direct + UEFI (all 11 direct checks true; 7 nonblank UEFI screenshots; OCR detected Debian Live XFCE desktop/chooser and AI Pendrive markers). ISO is 5,951,598,592 B, SHA256 `8883bad59f72de44411a3e9e8e0090aa28e8f839d7e7b7990c9e7000818e88a4` (3 chunks, 1900 MiB each). This is the first fresh ISO validating the Phase 1 UKI/verity/partitioning pipeline; hosted builds remain unsigned baseline (reduced assurance).
- **Minimal core 0.1.0** published: `v0.1.0-core` direct ISO (963,864,576 B, SHA256 `282bdf002b0f7834baf30c943a2d9ee930669ed44422f09381d00f8e75074842`), signed metadata verified; assembly run `52154907010`. Published ISO predates current runtime/repo/selection/kernel/installed-USB layers.
- Build env: `build-env/` pinned Debian snapshot `20261227T000000Z`, pinned base digest; shared container wrapper. Core/desktop/shared package names and software catalog packages were validated against pinned snapshot main + backports (except `rpmdevtools`, removed); `hyprland` `0.55.2+ds-1~bpo13+1`/`xdg-desktop-portal-hyprland`/`hyprpaper` in backports. Required kernel options (130) validated against Debian 6.12.117 config; build hook rechecks in image.
- Software selection default (`config/software-selection.json`, 38 options) resolves to 196 packages + repos `kernel-checkpatch`, `fedora-mock`; `software-groups.html` has 47 options across 5 groups/14 categories; `hyprland` option requests `debian-backports` (passes `--backports true`).
- Dual-mode USB: `--debian-installer live` + `debian-installer-launcher`/`ai-stick install-usb`/desktop entry; journald 256M/7d, logrotate 25M/3, tmpfiles, `ai-storage`. `ai-boot-setup` mode installed detection covered by offline tests.
- `v0.2.3-core` and `v0.2.3-desktop-xfce` components built from `3fd4858` (runs `52732534671`, `52732538602`); assemble run `52740162168` completed success; release `v0.2.3-desktop-xfce` was signed with project Ed25519 key, metadata-verified locally, and published public (latest).
- `v0.2.2-core` and `v0.2.2-desktop-xfce` components built from `06e9448` (runs `52580206674`, `52580208576`); assemble run `52586473802` completed success and release `v0.2.2-desktop-xfce` was signed and published public (historical).
- `v0.2.1-core` and `v0.2.1-desktop-xfce` components built from fixed `9f6efe5`; assemble run `52557149105` completed success; `v0.2.1-desktop-xfce` retained as historical validated release.
- QEMU smoke run `52742146236` completed success on `3fd4858` (version 0.2.3, desktop-xfce, mode `all`, host KVM): direct checks all true (Debian trixie, live cmdline/rootfs, core tools, ephemeral boot state, IPv6 denied by default, Quad9 DNS, airgap isolated, LUKS2/Btrfs persistence, profile packages, lightdm enabled); UEFI boot alive with 7 nonblank screenshots; OCR detected Debian Live XFCE desktop/chooser and AI Pendrive markers. Artifact uploaded (7-day retention). Prior smoke run `52598368171` passed v0.2.2 on `8222032`; earlier run `52561186261` passed v0.2.1 on `eab1b00`.
- Prior `v0.2.0` artifacts are superseded pre-fix builds; `v0.1.0-core` and `v0.2.0` remain historical only. Local build host has no `/dev/kvm`; all builds/smoke run in cloud (no local destructive/USB actions).
- Local build host: Fedora 42 Qubes AppVM, 4 vCPU, 9 GiB RAM, no `/dev/kvm`, rootful podman, no `swtpm`; no partition/VM/USB writes performed.

## 6. Active Features

- Core docs/HTML, application catalog/chooser, release/fetch/gdrive/signing/backup tooling, secret/path audits.
- Phase 1 helpers (verity, UKI builder, boot signing, persistence formatter/partitioning) + assembly wiring; shim/GRUB/UKI chain with per-profile UKIs and signed cmdline overrides; boot-menu modes Ephemeral/Persistent/Snapshot/Rescue/Wipe; `ai-boot-setup` (installed-mode detection, Secure Boot efivar/root-integrity detection, reduced-assurance reporting, Rescue masking, non-destructive Wipe marker); `ai-tray`/`ai-stick` status; `ai-persistence` boot-state/Snapshot ro/by-label resolution; `write-usb.sh` hash/type/mount/capacity/interactive confirmation + optional persistence partition; `verify-release.sh` metadata signature/hash/size; `partition-usb.sh` GPT partition 2 LUKS2 integrity + Btrfs.
- Runtime helpers: `ai-vault`, `ai-dns`, `ai-run`, `ai-net` minimal, `ai-mount`, `ai-wallpaper`, `ai-chooser`, `ai-control` (repos/storage/install-to-USB GUI+TUI entries), `ai-tray`, `ai-shell`, `ai-persistence`, `ai-stick` (+install-usb), `ai-firstboot`, `ai-agent`, `ai-app`, `ai-browser`, `ai-share`, `ai-compat`, `ai-vm` (Android SDK path), `ai-remote`, `ai-repo`, `ai-checkpatch`, `ai-mock`, `ai-catalyst`, `ai-storage`.
- Optional repos: Debian backports enabled by default; Qubes OS 4.3 domU (official key verified), Google cmdline-tools (SHA-1), Fedora mock (digest-pinned), Gentoo Catalyst (digest-pinned), kernel checkpatch (disabled by default, prerequisites fail-fast); repo enable/selection only configures source/state unless Google SDK selected in pre-build JSON (downloads cmdline-tools); high/medium risk confirmation.
- Software selection: `software-catalog.json` -> `software-groups.html` -> `software-selection.json` -> `resolve-selection.py` -> live-build packages/repos; `0150-ai-selection` hook enables selected repos after package install/checkpatch extraction; default selection includes full Xfce/agentic workstation set, all QEMU checks packages, python/node/etc.
- Kernel/hardware: `required-config.txt` 130 options checked by `check-kernel-config.sh` + `0200-ai-kernel-check` hook; `MODULES=most` initramfs conf; shared `hardware-support` layer appended to every profile including core (firmware, microcode, cryptsetup-initramfs, ntfs-3g/exfatprogs/FUSE/LVM/mdadm, WireGuard/OpenVPN, perl, debian-installer-launcher, Podman/Buildah/Skopeo/Distrobox/rootless stack).
- Installed USB/log limits: live-build `--debian-installer live`, launcher/desktop/`ai-stick install-usb`; journald/logrotate/tmpfiles caps; `ai-storage status|check|prune`; `ai-boot-setup` installed mode; normal apt updates in installed mode.
- Workflows now support `repository_dispatch` events `build-core`, `build-profiles`, `assemble-release` (qemu-smoke already supported) in addition to workflow_dispatch/tags for cloud build/smoke.
- Offline tests: `test-phase1-helpers.sh`, `test-assemble-iso.sh`, `test-runtime-helpers.sh`, `test-repo-tools.sh`, `test-selection-and-kernel.sh` (all wired into CI).
- Commit `4661e1c` (boot assurance reporting, rescue/wipe mode handling, persistence state/by-label fixes, write-usb safety) passed GitHub Actions CI run `52577581693`; smoke attempts on `0.2.2` exposed flaky prompt-driven direct-serial command delivery, fixed by transferring the guest command block as a base64 script file (`8222032`, tests extended) and validated by smoke run `52598368171`. Phase 1 commit `d6f1e66` passed CI run `52727202572`.

## 7. Pending / In-Progress

1. Physical Secure Boot/MOK hardware validation of a locally signed UKI build and real hardware boot testing remain manual; hosted builds are unsigned baseline.
2. Validate installed-USB Debian installer entry/launcher and bounded logs in cloud/QEMU.
3. Optional package presets not present in pinned Debian repos (Chrome/Brave/Tor Browser/Signal/VSCodium/Cursor/Zed/JetBrains) remain documented chooser/manual installs; external provider clients (Riseup/WARP) require user config/media.
4. End-to-end cloud build + KVM smoke for the new Phase 2-5 runtime/chooser changes (next version) has not yet been dispatched.

## 8. Known Issues

- `v0.2.3-desktop-xfce` ISO passed automated cloud KVM direct + UEFI smoke on `3fd4858` (signed metadata published), including the Phase 1 UKI/verity/partitioning pipeline, but is hosted-unsigned and not physical-hardware/Secure-Boot-MOK validated; installed-USB installer path remains unexercised end-to-end. `v0.2.2`/`v0.2.1` are historical; `v0.1.0-core`/`v0.2.0` are superseded pre-fix builds.
- Signed UKI/Secure Boot chain is implemented and covered by offline/assembly stub tests and CI, and the unsigned hosted pipeline was built and KVM-smoke-tested in v0.2.3, but a locally signed UKI image has not been booted/enrolled on physical Secure Boot hardware; MOK enrollment is documented as a manual shim/firmware step. Hosted builds produce unsigned UKIs with embedded root hashes and report reduced assurance; status reporting is not hardware attestation.
- `write-usb.sh` safety checks are covered offline with argument/negative tests; an actual whole-disk write path is intentionally never exercised on the build host (requires explicit user hardware consent). `v0.2.3-desktop-xfce` includes the current write/persistence pipeline and passed cloud QEMU smoke; physical device writes remain untested.
- Installed-USB mode via Debian live-installer is not yet exercised in cloud build/QEMU; requires separate target USB/disk (cannot install onto running live USB); apt source behavior and installer boot menu need verification after build.
- Mock/Catalyst containers rootless `--privileged` loop/mount behavior not validated in real VM; Qubes domU requires Xen/Qubes host; Google cmdline-tools selection downloads proprietary software and still needs runtime license acceptance; Waydroid/binderfs not covered by stock Debian kernel.
- Runtime helper coverage is implemented in offline tests, but `ai-net` profiles rely on user/system WireGuard configs and a TCP-capable transport for `vpn+tor` (fails closed otherwise); airgap uses `unshare -n`; no nftables kill-switch is installed yet. `ai-vm create` uses qemu:///session user ISO (no GPU passthrough). `ai-chooser add` records a chooser/desktop entry, not an immediate package install.
- Node conditional heap/vault key loading exists via `ai-env`/shell hooks and is offline-tested; UEFI smoke OCR validates rendered text rather than cryptographic boot attestation.

## 9. Connected Targets

- Build host: Debian 13 isolated VM/container (not connected). Local: Fedora 42 Qubes AppVM, 4 vCPU, 9 GiB RAM, no `/dev/kvm`, rootful podman, no `swtpm`.
- Emulator/test: host qemu-system-x86_64 present (TCG only); hosted QEMU smoke on `ubuntu-24.04` runners with KVM passed run `52742146236` on `3fd4858` (v0.2.3 desktop-xfce, direct + UEFI). Prior passed runs: `52598368171` (v0.2.2) and `52561186261` (v0.2.1).
- Physical USB/device: none attached or written. Remote Mac: none configured.

## 10. Last Updated

2027-01-01T20:41:50+05:30 — build agent (Phase 2-5 runtime/chooser helpers, desktop/vault/egress/storage/VM tests, docs/log sync; all offline suites green)
