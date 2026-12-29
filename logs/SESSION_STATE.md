# Session State — QEMU Smoke Fixes and Cloud Acceptance Rerun

## 1. Timestamp
2026-12-29T20:52:28+05:30

## 2. Current Objective
Trigger cloud rebuild version `0.2.1` (core + desktop-xfce), assemble release ISO, and run KVM QEMU smoke mode `all`; report remaining pending Roadmap work.

## 3. Discovered Facts
- Push `9f6efe5` succeeded; GitHub Actions CI run `52549961591` completed success on 2026-12-29T15:14:36Z.
- Latest QEMU smoke run is still failed run `52517874958` on old commit `df49951`; no post-fix smoke has run.
- Existing component releases `build-0.2.0-core` and `build-0.2.0-desktop-xfce` contain pre-fix images. `build-core.yml` skips if `manifest.json` exists, so use version `0.2.1` to guarantee rebuild; `build-profiles.yml` rebuilds and upload replaces assets.
- Workflows support `repository_dispatch` with `client_payload`; token from `~/.keys/github` can POST `/repos/octal-illumination/ai-pendrive/dispatches` (HTTP 204) but lacks `actions:write` for workflow_dispatch.
- GitHub Actions workflows: CI on push main (runs); build-core/build-profiles/assemble-release only via dispatch, tag, or workflow_dispatch; qemu-smoke only workflow_dispatch/repository_dispatch.
- Tarball/release old `v0.2.0-desktop-xfce` ISO exists; after fresh 0.2.1 assembly use `v0.2.1-desktop-xfce`.

## 4. File Changes
- `PROJECT_CONTEXT.md` updated build state/known issues/commit+CI status; pending HTML regen and log commit.
- Logs updated: `logs/CHANGELOG.md`, `logs/Audit-CHANGELOG.md`, `logs/Action-History.md`, `logs/commands-log.md`, `logs/SESSION_STATE.md`.
- Earlier code fix commit `9f6efe5`: hook unit enablement, core systemd-resolved, QEMU marker regex, UEFI OCR markers, testbed test, workflows/docs (already pushed).

## 5. Decisions & Rationale
- Use version `0.2.1` instead of overwriting `0.2.0`: `build-core` checks for existing manifest and skips rebuild for same version; new version preserves old artifacts and ensures fresh image contains fixed hook/package baseline.
- Run core + desktop-xfce builds only (profile payload `desktop-xfce`; matrix disables others) because QEMU smoke target is desktop-xfce and core is required by assembly.

## 6. Active Blockers
- None local; cloud rebuild/assemble/smoke pending.

## 7. Pending Work
1. Regenerate `PROJECT_CONTEXT.html`, run docs check, commit pushed fix status/log update and watch CI.
2. Dispatch `build-core` payload `{version: 0.2.1}` and `build-profiles` payload `{version: 0.2.1, profile: desktop-xfce}` via GitHub API; wait both success.
3. Dispatch `assemble-release` payload `{version: 0.2.1, profile: desktop-xfce}`; wait success.
4. Dispatch `qemu-smoke` payload `{version: 0.2.1, profile: desktop-xfce, mode: all, uefi_wait: 420}`; wait; inspect artifacts/logs; fix failures and repeat if needed.
5. Record outcome in logs/PROJECT_CONTEXT; answer user that full Roadmap phases beyond Phase 1 remain pending.

## 8. Full Context Dump
- Latest commit `9f6efe5`; repo clean after commit except current log/docs edits.
- Package baseline core now includes `systemd-resolved`; hook requires `ai-boot-setup.service`, `NetworkManager.service`, `systemd-resolved.service` to exist and enable; optional lightdm only if installed; libvirt service/socket units disabled if present.
- `testbed/test-qemu-checks.py` is in CI; all offline tests passed on 9f6efe5 CI.
- All builds/smoke must stay cloud (local host no `/dev/kvm`; user consent constraints for destructive/mount actions).

## 9. Next Agent Handoff Message
Regenerate HTML for PROJECT_CONTEXT, run docs check, commit+push log update, wait new CI. Then dispatch repository_dispatch build-core 0.2.1 + build-profiles 0.2.1 desktop-xfce in parallel, wait, dispatch assemble-release, wait, dispatch qemu-smoke mode all, monitor. Do not print token; do not mount/write external storage or run local builds.
