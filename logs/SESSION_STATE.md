# Session State — Research Q&A: Kernel/Modules, Chooser, Install-to-USB, Cloud Build Status

## 1. Timestamp
2026-12-29T08:07:26+05:30

## 2. Current Objective
Answer user's four questions (kernel/module coverage, software group choices, install-to-USB feasibility, why no cloud build/KVM smoke) with research only; no implementation/build action requested. Logs updated; no code changes.

## 3. Discovered Facts
- Remote `main` at `442d333` (last pushed); latest CI runs `52422196984`/`52422626828` success. Only CI validate workflow ran; no cloud build/assemble/QEMU smoke for latest commits.
- Debian stock kernel `linux-image-amd64 6.12.117-1` config (merged Debian `config/config` + `amd64/config`) has needed modules/options as detailed in `logs/researched-ideas.md`: dm-crypt/integrity/verity + roothash signature, squashfs/overlay/btrfs/ext4/xfs/f2fs/exfat/vfat/ntfs/cifs/9p/virtiofs, user/net/pid namespaces, cgroups, seccomp, keys, nf_tables/veth/bridge/tun/wireguard/vxlan/macvlan, KVM/INTEL/AMD, VFIO/VFIO_PCI, IOMMU, virtio blk/net/console/balloon, DRM_VIRTIO_GPU/QXL/VMWGFX, VSOCKETS/VHOST_NET/VHOST_VSOCK, EFI_STUB, XEN/PVH/frontends, DRM_I915/AMDGPU/NOUVEAU/XE, SND_HDA_INTEL/USB_AUDIO, cfg80211/mac80211/Bluetooth modules. `CONFIG_NTFS3_FS` absent (ntfs-3g FUSE used), binderfs/Waydroid not enabled, TPM config names not found but swtpm/vTPM userspace proxy exists.
- Debian live-boot initramfs hook (`live.hook`, version `1:20250815~deb13u1`) adds dm-verity, loop, squashfs, overlay, sd_mod, vfat/exfat/ntfs, net modules; no explicit cryptsetup/dm-crypt in initramfs (persistence unlock is post-boot via `ai-persistence`).
- Repo gaps found: no custom kernel fragment/initramfs module config; full firmware only desktop-xfce (core has firmware-linux-free+iwlwifi; hyprland/kde/sway/dev/android/browser/ai lack full nonfree/GPU/Wi-Fi firmware); cryptsetup-initramfs/ntfs-3g/exfatprogs/wireguard-tools/openvpn only desktop-xfce; perl/linux-source only via live-build-tooling (android/dev/desktop-*) so kernel-checkpatch default-enabled on core/browser/ai has missing prerequisite; podman only in virtualization (non-core), so mock/catalyst fail on core; Java/default-jdk only android-dev profiles; google-android only warns if Java missing.
- Existing chooser: `config/chooser/applications.csv/.html/.xlsx`, 121 rows, 16 categories (File managers 10, Editors/IDEs 15, TUI/readers 11, Documents 11, Images 7, Video 4, Music 5, Browsers 6, Communication 9, Remote desktop 4, File sharing 7, VMs 5, Windows compat 2, Networking 6, Development 10, Desktop/system 9); HTML checkboxes/default/custom name+URL, localStorage and `applications-selection.json` export; `ai-chooser` only `open|list|add` (add writes .desktop entry); no groups/bundles/package apply/build integration; build workflow only has version+profile inputs.
- Install-to-USB research: current `build-rootfs.sh` uses `--debian-installer none`; live-build supports `--debian-installer live` (includes live-installer udeb to install live system to disk; per lb_config man). Trixie snapshot has `calamares 3.3.14-1`, `calamares-settings-debian 13.0.13-1`, `debian-installer-launcher 44`; `live-installer` not a regular package (udeb). Options/tradeoffs documented in researched-ideas; no action taken.
- Cloud build status: build workflows (`build-core.yml`, `build-profiles.yml`, `assemble-release.yml`) trigger on tags (`build-core-*`, `build-profiles-*`, `assemble-release-*`) or `workflow_dispatch`; `qemu-smoke.yml` triggers `workflow_dispatch` or `repository_dispatch` types `qemu-smoke`. GitHub token in `~/.keys/github` earlier lacked `actions:write` (workflow_dispatch 403; repository_dispatch 204). Published release remains `v0.1.0-core` minimal 37-package core; old QEMU smoke run `52191057618` success on `e6ccb15`.

## 4. File Changes
- Only log files updated during this Q&A (no source/config/workflow changes):
  - `logs/researched-ideas.md` (new kernel/chooser/install-to-USB/build-status research section)
  - `logs/output-history.md`
  - `logs/Audit-CHANGELOG.md`
  - `logs/CHANGELOG.md`
  - `logs/Action-History.md`
  - `logs/commands-log.md`
  - `logs/SESSION_STATE.md`

## 5. Decisions & Rationale
- No implementation changes because user explicitly said install-to-USB is question-only and asked for answers/research; global Rule 1 requires consent before modifications/builds.
- Recommend future additions (pending user choice): explicit kernel config fragment + `/etc/initramfs-tools/modules` + hardware/firmware layer and fix profile-dependent prerequisites; software group manifest + chooser/CI selection; optional live-installer/Calamares install-to-USB mode (needs explicit design/consent); cloud build/KVM smoke after choosing version/profile and either pushing tags or granting actions:write / adding repository_dispatch to build workflows.
- Do not run local builds/KVM due host resources and user constraint; do not publish tags/releases without explicit consent (Linux Rule 7).

## 6. Active Blockers
- Waiting for user's decisions/approval on (1) software groups to implement/select, (2) install-to-USB mode implementation choice (live-installer vs Calamares vs custom script), (3) whether to add kernel/firmware fixes, (4) cloud build version/profile and trigger authorization (tag push vs token/permission change).
- GitHub token lacks `workflow_dispatch` actions:write; only repository_dispatch works (qemu-smoke supports it; build/assemble workflows do not).
- No latest cloud ISO build/KVM smoke exists; old `v0.1.0-core` release predates recent features.

## 7. Pending Work
1. User to confirm software group list/defaults and whether to implement chooser/group selection + package application.
2. User to confirm install-to-USB implementation choice if desired (Debian live-installer `--debian-installer live`, Calamares, or custom `ai-stick install`); requires second target USB/installer design, bootloader/Secure Boot/LUKS/initramfs changes, destructive-consent handling.
3. User to approve kernel/firmware/dependency fixes (kernel config fragment/initramfs modules, firmware layer, checkpatch/mock/catalyst/Java prerequisites by profile).
4. User to approve cloud build version/profile + KVM smoke trigger method; then run `build-core`/`build-profiles`/`assemble-release`/`qemu-smoke` via approved path and record results.
5. Continue Roadmap phases after decisions.

## 8. Full Context Dump
- Kernel config source used: `https://salsa.debian.org/kernel-team/linux/-/raw/debian/latest/debian/config/config` + `.../amd64/config`; snapshot package `linux-image-amd64 6.12.117-1`, `linux-config-6.12 6.12.117-1`; live-boot `1:20250815~deb13u1` initramfs hook fetched from sources.debian.org.
- Installer package availability from pinned snapshot `Packages` (`20261227T000000Z`): `calamares 3.3.14-1`, `calamares-settings-debian 13.0.13-1`, `debian-installer-launcher 44`; live-build `--debian-installer live` documented in `/tmp/live-build/manpages/en/lb_config.1`.
- No source changes made; logs only. Git worktree has log modifications pending commit/push after user response (or commit/push log sync).
- Current release/CI facts: `v0.1.0-core` release exists; local/remote HEAD `442d333`; CI runs `52422196984` (`64c4b3a`) and `52422626828` (`442d333`) success; old QEMU smoke run `52191057618` success.

## 9. Next Agent Handoff Message
Read this file and `logs/researched-ideas.md` for full findings. Answer user's questions clearly and ask which follow-up changes/builds they approve; do not modify code or trigger builds/tags without explicit instruction. If user approves implementation, first propose the exact kernel/firmware/chooser/install-to-USB plan; if user approves cloud build, choose the trigger path (tag push vs fixing workflow_dispatch permission or adding repository_dispatch to build workflows) and record results in logs.
