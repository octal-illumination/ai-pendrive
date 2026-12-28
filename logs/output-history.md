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
