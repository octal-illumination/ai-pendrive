# Session State — QEMU Smoke Fixes and Cloud Rerun

## 1. Timestamp
2026-12-29T20:42:56+05:30

## 2. Current Objective
Commit/push boot-setup + QEMU smoke fixes, pass CI, then rebuild core/desktop-xfce components, assemble ISO, and rerun KVM QEMU smoke until acceptance checks pass.

## 3. Discovered Facts
- Failed run 52517874958 on v0.2.0-desktop-xfce: direct checks passed boot/os/tools/ipv6/dns/packages/lightdm; failed `boot_state_ephemeral`, `airgap_isolated`, `persistence_luks_btrfs`. UEFI booted XFCE desktop (screenshots nonblank) but OCR marker check failed because OCR text says `Al Pendrive`/`Debian Live user`/`Applications`.
- Root cause boot env: `0100-ai-defaults.hook.chroot` single-systemctl enable aborted when `systemd-resolved.service` (and core `lightdm.service`) was missing in selection-built image; `|| true` hid failure so ai-boot-setup/NetworkManager were not enabled and /run/ai-pendrive/boot.env absent.
- Root cause airgap/persist: `_block` used `{NAME}_BEGIN__` but guest emits `__{NAME}_BEGIN__`, returning empty blocks.
- Fixed package baseline: `systemd-resolved` added to `config/package-lists/core.list.chroot`.
- Git baseline: HEAD df49951 (origin/main); worktree now contains fixes + logs/docs updates. Token file `~/.keys/github` valid (used earlier for API run fetch); no token values printed.
- Local host no /dev/kvm; all builds/smoke via GitHub Actions; release tag currently v0.2.0-desktop-xfce (old ISO lacks latest hook/package fix; needs rebuild).
- CI triggers via repository_dispatch (token lacks actions:write): events build-core, build-profiles, assemble-release, qemu-smoke with client_payload version/profile/mode/uefi_wait. Payload version 0.2.0, profile desktop-xfce.

## 4. File Changes
- Modified `config/hooks/live/0100-ai-defaults.hook.chroot`: presence-guarded unit_exists; required enable loop fails closed; optional lightdm; libvirt service/socket disable loop; fish/getent shellcheck clean; find for linux-source.
- Modified `config/package-lists/core.list.chroot`: added systemd-resolved.
- Modified `testbed/qemu_direct_checks.py`: double-underscore `_block` regex.
- Modified `.github/workflows/qemu-smoke.yml`: OCR markers include ai app chooser/debian live user/applications; message updated.
- Modified `.github/workflows/ci.yml`: run test-qemu-checks.py.
- Added `testbed/test-qemu-checks.py`: offline regression for markers/evaluate.
- Updated `PROJECT_CONTEXT.md` (+ HTML regenerate), logs/CHANGELOG.md, logs/Audit-CHANGELOG.md, logs/Action-History.md, logs/commands-log.md, logs/SESSION_STATE.md (this file).

## 5. Decisions & Rationale
- Fail build when baseline units missing rather than silently `|| true`: prevents shipping images without boot setup/DNS/NM enabled. Optional lightdm only if installed so core works.
- Rely on desktop/user OCR markers ("debian live user", "applications", "ai app chooser") in addition to boot text: real desktop screenshot OCR misreads "AI" as "Al"; still requires Debian live content and already nonblank UEFI alive check.
- Keep systemd-resolved in core baseline: NM config ships dns=systemd-resolved and runtime ai-dns expects resolved; prevents absent resolver stack across profiles.
- Rebuild components before smoke: old ISO was built with broken hook and lacks resolved/boot.env; rerun against old ISO would still fail boot_state.

## 6. Active Blockers
- None local; push/CI/build/assemble/smoke pending. No external storage actions.

## 7. Pending Work
1. Regenerate PROJECT_CONTEXT.html (Rule 18) and docs check; commit all changes and push main.
2. Wait CI validate success.
3. Trigger repository_dispatch build-core version 0.2.0; build-profiles version 0.2.0 profile desktop-xfce; wait both; trigger assemble-release version 0.2.0 profile desktop-xfce; wait success.
4. Trigger qemu-smoke payload version 0.2.0 profile desktop-xfce mode all uefi_wait 420; monitor; confirm direct + UEFI + OCR pass. Record results in logs and PROJECT_CONTEXT.
5. If failures, inspect logs/artifacts, fix, repeat.

## 8. Full Context Dump
- Offline test results all passed: QEMU direct check test, phase1 helpers, assemble-iso, runtime helpers, repo tools, selection/kernel; shellcheck hook clean; py_compile clean.
- QEMU run dir artifact 52510617284 showed previous serial: desktop login worked, package/tools checks pass; direct harness now sends line-by-line (df49951).
- Current ISO release: v0.2.0-desktop-xfce from prior fixed assembly workflows; releases build-0.2.0-core etc exist.
- Workflow run IDs: prior CI success 52435122334 (older commit); failed QEMU 52510617284 and 52517874958 captured in logs/run.

## 9. Next Agent Handoff Message
Finish docs HTML regen for PROJECT_CONTEXT, run docs check/audits, commit and push. Wait CI, then dispatch build-core/build-profiles/assemble-release/qemu-smoke for 0.2.0 desktop-xfce via GitHub API using token from `~/.keys/github` (do not print token), monitor and record results. Do not run local builds or mount external storage.
