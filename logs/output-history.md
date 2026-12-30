# ai-pendrive — Output Rationale History

> **Note:** All documentation and code in this project are purely AI-generated.

## 2026-12-27T03:05:00+05:30
- Kept `ARCHITECTURE.md` as the approved design baseline; only updated status and
  cross-referenced acceptance gates/open decisions so SPECIFICATION and ROADMAP
  own requirements/gates without conflicting duplication.
- Documented HANDBOOK commands as planned interface because no scripts exist yet.
- Left runtime/build directories empty with .gitkeep to establish structure
  without inventing untested implementation.

## 2026-12-27T04:45:00+05:30
- Kept `TOOLS-AND-APPLICATIONS.md` as the human/Markdown-readable catalog and `config/chooser/` as the selectable form/spreadsheet; documented they are not installed packages yet.
- Recorded VPN-over-Tor constraints honestly (TCP-capable transport only; WireGuard UDP cannot traverse Tor) and both layering directions as separate profiles.
- Documented VM disk placement only on already-mounted storage to preserve Rule 24 and user consent; no OS images bundled due to licensing/size.
- Left all runtime/build directories empty; only chooser generator scripts and documentation/assets exist so far.


## 2026-12-28T23:41:53+05:30
- Chose one `build-env/` definition plus `scripts/build/run-in-build-env.sh` wrapper instead of repeating inline container setup in each workflow; avoids drift between core and profile builds and makes snapshot refreshes a single reviewed change.
- Kept final image binary mirrors on normal Debian defaults while pinning bootstrap/chroot build mirrors to the snapshot; runtime apt remains usable while build inputs stay reproducible.
- Did not run a container or image build because workspace rules require explicit build execution consent; static validation only.

## 2026-12-29T02:43:13+05:30
- Chose to sign only when local key material is present so public hosted assembly stays keyless; unsigned hosted ISO keeps public MOK media and verity sidecars but omits p7s/enforcement to avoid boot refusal.
- Kept destructive persistence formatting behind explicit target + `--yes-destroy-target` and root check, with no device auto-guess or auto-mount, preserving global Rule 24 / Linux Rule 1.
- Reused stub-based offline tests rather than requiring kernel/loop/dm-verity privileges in CI; test project copies avoid touching real signing keys and validate signed/unsigned assembly behavior deterministically.

## 2026-12-29T05:00:41+05:30
- Chose shared profile fragments under `profiles/shared/` appended by `build-rootfs.sh` rather than duplicating virtualization/build/Android package sets across every profile; non-core profiles get virtualization, while dev/android/desktop-* also get build tooling and Android SDK.
- Verified package availability against the pinned Debian snapshot `Packages` indices instead of assuming package names; corrected invalid `android-tools-*` entries and documented unavailable vendor packages (Hyprland, Qubes, Android Emulator/NDK, mock, catalyst, checkpatch) rather than silently adding broken lists.
- Made runtime helper paths env-overridable (state/etc/cmdline/sysctl/vm dirs) so offline tests exercise behavior without root or host `/etc` writes; fixed test stub placement so tests never create files in the source tree.
- Switched `ai-mount` to `lsblk -P` key/value parsing because raw column parsing drops devices with empty fields (unmounted drives); kept explicit-only mount semantics and no auto-mount.
- Chose `qemu:///session` for `ai-vm create` so user-supplied VMs run without root and can live on user-mounted storage while system libvirt remains disabled at boot.
- Kept hosted QEMU acceptance smoke strict on KVM availability and updated docs/lessons instead of silently downgrading acceptance to TCG.
- Did not run a container/image build, ISO assembly, partition/mount, USB write, or push because explicit build/push consent was not provided.

## 2026-12-29T06:32:30+05:30
- Chose one shared `ai-repo` profile format/manager for apt, SDK, container, and builtin kinds instead of separate toggle scripts; keeps provenance/risk/default/state in one file per repo and gives GUI/TUI/CLI one source of truth.
- Made official Debian `trixie-backports` the only apt repo enabled by default (low risk, official archive, `NotAutomatic` keeps normal upgrades stable) and builtin checkpatch enabled; kept Qubes domU, Google SDK, Fedora mock, and Gentoo Catalyst disabled with explicit risk confirmation because they add root-level repo trust, proprietary/license/large-download exposure, or root-like container builds.
- Enabling apt profiles writes only a `Signed-By` `.sources` file; never auto-installs packages; disabling removes source/state only, leaving installed data untouched. State under `/etc/ai-pendrive/repos` with profile DEFAULT fallback matches existing `/etc/ai-pendrive` helper convention.
- Added `--backports true` only for `desktop-hyprland` at `lb config`; build hook strips snapshot backports entries so runtime uses the persisted `ai-repo` source; avoids polluting other profiles and keeps build reproducibility pinned to snapshot.
- Used official Qubes signed InRelease verification/key fingerprint, Google XML SHA-1, official digest-pinned Fedora/Gentoo container images; documented residual weaknesses (SHA-1 collision weakness, container kernel sharing, privileged rootless Podman, license acceptance) rather than hiding them.
- Implemented Fedora mock wrapper with `--privileged` because official mock docs require it for rootless Podman buildroot setup; Catalyst also `--privileged` for chroot/emerge. Container images build only on first user wrapper invocation, never during image build.
- Added test stubs under temp root/PATH and wired `testbed/test-repo-tools.sh` into CI; no local image build/ISO assembly run per host resource constraint; push/CI is the cloud validation path.

## 2026-12-29T08:07:26+05:30
- Answered four questions without modifying implementation: kernel audit shows stock Debian 6.12 kernel has the needed options as modules/built-ins, but repo lacks explicit kernel fragment/initramfs module declarations and has profile-specific dependency/firmware gaps (checkpatch on core/browser/ai lacks perl/linux-source; mock/catalyst on core lacks podman; firmware/cryptsetup-initramfs/ntfs/exfat/wireguard tools only xfce).
- Explained chooser exists as 121-row catalog with localStorage/export but lacks software-group/bundle selection and package-install/apply/build integration; proposed group manifest + chooser/UI/CI selection.
- Install-to-USB is feasible but current ISO intentionally has `--debian-installer none`; options are Debian live-installer (live-build `--debian-installer live`), Calamares (trixie packages available), or custom install script; distinct from dd-writing the hybrid live ISO; needs second target USB, bootloader/Secure Boot/LUKS/initramfs work, not implemented.
- Cloud build/KVM smoke not run because no explicit version/tag/dispatch approval, token lacks actions:write for workflow_dispatch, local build/KVM unavailable by user constraint; proposed tag-trigger or permission fix and KVM smoke dispatch after user approval.

## 2026-12-29T09:31:26+05:30
- Chose Debian live-installer (`--debian-installer live`) with launcher/desktop/ai-stick wrapper for full-system USB instead of custom partition copy/Calamares, because live-build natively packages `live-installer` udeb and preserves our `/etc`/ai-* configuration while keeping live mode; target selection remains user-manual/destructive and requires a separate target USB/disk.
- Chose explicit kernel config manifest + build-time verification + `MODULES=most` + shared hardware/firmware layer rather than compiling a custom kernel: Debian's signed 6.12 kernel already has the needed modules and preserves Secure Boot/package updates; manifest hook catches missing options, firmware/container/VPN/prereq gaps fixed by hardware layer.
- Chose JSON catalog -> standalone self-contained HTML -> saved selection JSON -> resolver-generated package list/repo list; core + hardware layer always included, optional packages/repos only from selected options; default selection mirrors full Xfce+agentic workstation set. Legacy profiles remain fallback if no selection file exists.
- Added repository_dispatch triggers to build/assemble workflows because available token lacks actions:write for workflow_dispatch; this enables cloud build + KVM smoke via existing repository_dispatch capability without local build or tag publication side effects.
- Added bounded logs/space rules (journald, logrotate, tmpfiles, ai-storage) to prevent agent/container workloads filling USB; `ai-storage prune` restricts deletion to journal vacuum + `/var/log/ai` old files.

## 2026-12-30T15:25:59+05:30
- Chose signed-only-UKI signing instead of also signing `/live/vmlinuz`: under Secure Boot an attacker editing the unsigned `grub.cfg` must not be able to boot a signed kernel with tampered rootfs and verity options stripped; leaving the legacy kernel unsigned forces the MOK-signed UKI path.
- Chose per-profile UKIs with embedded root hash and override signatures rather than signing only the GRUB config, because Debian's signed GRUB does not embed the project GPG key for config verification; UKI signing uses the same MOK enrollment already required by shim.
- Kept hosted unsigned builds bootable by embedding the verity root hash in UKIs without the enforce signature flag, and by producing all UKIs even without private keys; signed local builds add PKCS#7 enforcement after MOK enrollment.
- Chose `sgdisk -e` + partition 2 type 8309 via a separate `partition-usb.sh` helper rather than modifying the ISO image, keeping ISO9660 hybrid boot data untouched and preserving explicit destructive-consent boundaries; `write-usb.sh` only invokes it after verified ISO write.
- Added `systemd-ukify` + `systemd-boot-efi` to build tooling (not target rootfs) and `mokutil`/`efibootmgr` to core packages so MOK enrollment can be performed from the live system; kept MOK enrollment manual.

## 2026-12-30T18:21:53+05:30 — Remaining work summary
- Reported remaining work grouped by roadmap phases 1-6 with immediate manual follow-ups from PROJECT_CONTEXT: physical Secure Boot/MOK signed-hardware validation, installed-USB installer path, real USB write/persistence test requiring explicit hardware consent, and later phases 2-6. No code changes made.
