# Session State — Kernel/Hardware Fixes, Software Selection, Dual-mode USB, Cloud Build/KVM Pending

## 1. Timestamp
2026-12-29T09:31:26+05:30

## 2. Current Objective
Implement user's four requests, pass local/CI tests, commit/push, then trigger GitHub cloud build (core + profile) and KVM QEMU smoke via repository_dispatch; record results.

## 3. Discovered Facts
- Latest remote before this work: `4cad0e1` (logs Q&A), CI run `52435122334` success. Worktree now contains uncommitted implementation from this turn.
- Debian stock kernel 6.12.117 merged config passes 130-option manifest `config/includes.chroot/usr/share/ai-pendrive/kernel/required-config.txt`; live-boot hook adds dm-verity/squashfs/loop/overlay/sd_mod/net modules; MODULES=most config shipped.
- Software catalog: 5 groups, 14 categories, 47 options, 220 unique packages validated against pinned trixie main+backports (`rpmdevtools` removed as absent). Default selection 38 options -> 196 packages + repos kernel-checkpatch, fedora-mock; HTML has 47 checkboxes and Save/Download JSON.
- Build-rootfs appends hardware-support list to every profile including core; non-core uses selection JSON if present else legacy profile/shared; `--debian-installer live` enables live-installer; live-build snapshot has `live-installer` udeb and `debian-installer-launcher` package 44; binary apt sources use deb.debian.org normal Debian mirrors.
- Workflows modified: repository_dispatch types build-core, build-profiles, assemble-release (qemu-smoke existing); payload version/profile fallbacks; YAML parses.
- Local checks passed: loop5 tests, shellcheck, bash -n, py_compile, YAML parse, docs `--check`/equality, secret/path audits.
- No local image build/KVM run; user previously directed cloud resources only (local host no /dev/kvm).

## 4. File Changes
- New: `config/includes.chroot/usr/share/ai-pendrive/kernel/required-config.txt`, `usr/lib/ai-pendrive/check-kernel-config.sh`, `etc/initramfs-tools/conf.d/90-ai-live.conf`, `config/hooks/live/0200-ai-kernel-check.hook.chroot`, `profiles/shared/hardware-support.list.chroot`, `config/chooser/software-catalog.json`, `scripts/generate-software-chooser.py`, `config/chooser/software-groups.html`, `config/software-selection.json`, `scripts/build/resolve-selection.py`, `config/hooks/live/0150-ai-selection.hook.chroot`, `ai-storage`, `ai-install-usb.desktop`, `journald/logrotate/tmpfiles configs`, `testbed/test-selection-and-kernel.sh`.
- Modified: `scripts/build/build-rootfs.sh`, `ai-repo`, `repo-common.sh`, `ai-boot-setup`, `ai-stick`, `ai-control`, repo README/kernel-checkpatch conf, `test-repo-tools.sh`, `test-runtime-helpers.sh`, `qemu_direct_checks.py`, workflows `build-core/build-profiles/assemble-release/ci`, docs (HANDBOOK/SPEC/ARCH/TOOLS/ROADMAP/PROJECT_CONTEXT + HTML), logs.

## 5. Decisions & Rationale
- Kernel: rely on Debian signed kernel + manifest/hook verification + MODULES=most + shared hardware layer (full firmware/microcode/storage/VPN/perl/installer/Podman) applied to all profiles including core; no custom kernel compile.
- Selection: JSON catalog -> generated self-contained HTML with checkboxes/save; resolver recomputes packages/repos and fails invalid options; core+hardware always included; default selection is full Xfce/agentic workstation; legacy profiles fallback when selection absent.
- Repo prerequisites fail fast (Podman/Java/checkpatch+perl); kernel-checkpatch default disabled and selected via catalog with linux-source/perl; Google SDK selection downloads cmdline-tools into ISO (license remains runtime); Qubes/mock/catalyst enable profile state/source only.
- Dual-mode: Debian live-installer `--debian-installer live` + launcher/desktop/`ai-stick install-usb`; installed mode detected when boot=live absent; separate target USB required; normal apt sources in binary stage. Bounded logs: journald caps 256M/64M/7d, logrotate 25M/3, tmpfiles cache cleanup, ai-storage check/prune.
- Cloud trigger: added repository_dispatch events because token lacks actions:write for workflow_dispatch; use `gh api repos/octal-illumination/ai-pendrive/dispatches -f event_type=... -f client_payload[...]`.

## 6. Active Blockers
- None local; implementation uncommitted at time of writing. Cloud build/KVM smoke pending commit/push + CI success.
- Build profile strategy to choose: likely version `0.2.0`, build core + desktop-xfce first; assemble `v0.2.0-desktop-xfce`; dispatch qemu-smoke with mode all. Other profiles available via same repo dispatch.

## 7. Pending Work
1. Commit all changes (code/catalog/docs/HTML/logs), push `main`; monitor CI run; fix failures.
2. Trigger repository_dispatch `build-core` version 0.2.0; `build-profiles` version 0.2.0 profile desktop-xfce; wait; trigger `assemble-release` version 0.2.0 profile desktop-xfce; wait; then `qemu-smoke` payload version 0.2.0/profile desktop-xfce/mode all/uefi_wait 420.
3. Monitor runs, download/check logs for kernel check/hardware/installer/selection failures; fix/rebuild as needed; record results in logs/SESSION_STATE.
4. If cloud build succeeds, optionally build additional profiles (hyprland/android/dev) as time permits; report ISO/KVM status.

## 8. Full Context Dump
- CI workflow tests: phase1, assemble, runtime, repo-tools, selection-and-kernel. `github.token` in build/assemble workflows has contents:write for releases; `qemu-smoke` requires KVM (earlier hosted success on ubuntu-24.04).
- repository_dispatch payload field names: `version`, `profile`, `mode`, `uefi_wait` (workflows read client_payload.version/profile; qemu reads client_payload.mode etc).
- Default selection repos kernel-checkpatch + fedora-mock; hook 0150 enables them in chroot (requires checkpatch extracted by 0100 and podman installed via hardware layer).
- Live-build `--debian-installer live` snapshot installer packages verified: live-installer udeb exists; debian-installer-launcher 44 in main.
- No code changes pending before commit; docs generated.

## 9. Next Agent Handoff Message
Read this file and `git status`; stage/commit/push implementation; wait CI; then trigger cloud build/assemble/qemu smoke via repository_dispatch using GH_TOKEN from `~/.keys/github`; monitor `gh run list/view` and record results/pending in logs. Do not build locally or attach/mount storage without explicit permission.
