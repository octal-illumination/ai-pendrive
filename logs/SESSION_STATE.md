# Session State — Phase 1 Boot Assurance, Persistence Fixes, Write-USB Safety

## 1. Timestamp
2026-12-29T23:06:23+05:30

## 2. Current Objective
Commit and push the latest Phase 1 runtime boot-assurance/rescue/wipe/persistence fixes and write-usb safety changes; verify CI; then rebuild/assemble/smoke a new ISO to exercise them.

## 3. Discovered Facts
- Baseline `641f2f4` (`v0.2.1` docs/smoke pass) was clean before edits.
- `ai-persistence` never loaded `/run/ai-pendrive/boot.env`; Snapshot mode could mount rw. Fixed by calling `ai_load_state`; default `/dev/disk/by-label/AI_PERSISTENCE` also failed strict partition regex. Fixed via `readlink -f` before validation.
- `ai-boot-setup` previously wrote only mode/ipv6/mac; added Secure Boot detection (`SecureBoot-*` efivar byte at offset 4), signed dm-verity cmdline flag detection (`dm-verity-enforce-roothash-signature`), full/reduced assurance, rescue runtime masks, wipe marker.
- Offline suites all passed after edits: `test-qemu-checks.py`, `test-phase1-helpers.sh`, `test-assemble-iso.sh`, `test-runtime-helpers.sh`, `test-repo-tools.sh`, `test-selection-and-kernel.sh`, plus bash/py compile and secret/path audits.
- No local device writes, mounts, builds, or KVM actions performed.

## 4. File Changes
- `config/includes.chroot/usr/lib/ai-pendrive/common.sh`: added `ai_assurance_state`.
- `config/includes.chroot/usr/local/bin/ai-boot-setup`: Secure Boot/root-integrity detection, boot.env fields, reduced-assurance warning, rescue masks, wipe marker.
- `config/includes.chroot/usr/local/bin/ai-persistence`: `ai_load_state` before actions; by-label symlink resolution before block/partition validation.
- `config/includes.chroot/usr/local/bin/ai-tray`, `ai-stick`: status includes secure_boot/root_integrity/assurance; tray warns when reduced.
- `scripts/write-usb.sh`: hash checked before device access; resolve `/dev`; disk/loop-only; refuse mounted disks/children; capacity check; typed `WRITE <device>` confirmation unless `--yes-destroy-device`.
- `testbed/test-runtime-helpers.sh`, `testbed/test-phase1-helpers.sh`: added offline regressions.
- `ARCHITECTURE.md`, `HANDBOOK.md`, `SPECIFICATION.md` (LL-033), `ROADMAP.md` (write-usb checked), `PROJECT_CONTEXT.md`, project logs updated.
- HTML siblings regenerated after doc edits (pending final command).

## 5. Decisions & Rationale
- Wipe mode stays non-destructive by design: records `wipe-pending` marker and requires explicit `ai-persistence wipe --yes-destroy`; avoids accidental erase.
- Assurance reporting uses firmware efivar state + signed verity cmdline intent; explicitly documented as status, not hardware attestation.
- Rescue mode masks NetworkManager/systemd-resolved/sshd/tailscaled/lightdm via `/run/systemd/system` symlinks for the boot only.
- `write-usb.sh` requires whole disk/loop and unmounted target; refuses ISO hash mismatch before probing/writing device.
- Kept signed UKI/GRUB override enforcement and physical USB validation out of this change (remaining Phase 1/6 work).

## 6. Active Blockers
- None offline. Remaining work is roadmap scope; `v0.2.1` ISO predates these latest runtime changes.

## 7. Pending Work
1. Regenerate HTML siblings (`ARCHITECTURE`, `HANDBOOK`, `SPECIFICATION`, `ROADMAP`, `PROJECT_CONTEXT`), run generator `--check` + 18e equality diff, commit and push.
2. Watch GitHub Actions CI on the commit.
3. Rebuild core + desktop-xfce components, assemble, sign/publish, and rerun hosted KVM QEMU smoke to exercise latest changes.
4. Remaining Phase 1+: signed UKI/GRUB override enforcement, partition/LUKS ISO integration, persistence GUI, Phase 2-5 features, physical hardware validation.

## 8. Full Context Dump
- Runtime state file: `/run/ai-pendrive/boot.env` now carries `AI_MODE`, `AI_IPV6`, `AI_MAC`, `AI_SECURE_BOOT`, `AI_ROOT_INTEGRITY`.
- Assurance is `full` only when `AI_SECURE_BOOT=enabled` and `AI_ROOT_INTEGRITY=signed-verity`; otherwise `reduced`.
- `write-usb.sh` usage: `bash scripts/write-usb.sh --device /dev/sdX --iso FILE [--sha256 HASH] [--yes-destroy-device]`.
- Secret/PAT hygiene: never print token; use `$(tr -d '\r\n' < ~/.keys/github)` only in quoted contexts / env variables.

## 9. Next Agent Handoff Message
Run HTML regeneration/check for modified core docs, commit/push the change set, verify CI, then ask whether to trigger a new cloud version rebuild + KVM smoke (requires version label bump and local release signing/publish). Do not perform any local device writes, mounts, or physical hardware actions.
