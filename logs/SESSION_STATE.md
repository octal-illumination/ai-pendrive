# Session State — v0.2.1 Release and QEMU/KVM Smoke Pass

## 1. Timestamp
2026-12-29T22:00:23+05:30

## 2. Current Objective
Report completion status to user; remaining pending items are Roadmap work beyond the validated v0.2.1 foundation ISO.

## 3. Discovered Facts
- CI run `52561092762` passed on `eab1b00`.
- `v0.2.1-core` + `v0.2.1-desktop-xfce` component builds succeeded (runs `52551689987`, `52551690375`); assemble run `52557149105` succeeded.
- Draft QEMU smoke run `52559277963` failed because release was still draft; fixed by `scripts/ci/sign-published-release.sh v0.2.1-desktop-xfce --publish`; metadata verified with `verify-release.sh --meta-only`.
- QEMU/KVM smoke run `52561186261` on `eab1b00` completed success: direct dict all true, UEFI 7 nonblank screenshots, OCR detected Debian Live XFCE desktop markers. Artifact 1.19 GB id 18162322593.
- Release `v0.2.1-desktop-xfce` is public, signed.
- First smoke log: `logs/run/qemu-smoke-52561186261.log`.

## 4. File Changes
- `PROJECT_CONTEXT.md`: updated build state, pending, known issues, targets, last updated.
- `ROADMAP.md`: added checked Phase 1 milestone for cloud build/assemble/sign/publish + KVM smoke.
- `logs/CHANGELOG.md`, `logs/Audit-CHANGELOG.md`, `logs/Action-History.md`, `logs/commands-log.md`, `logs/SESSION_STATE.md` updated.
- HTML siblings to regenerate for `PROJECT_CONTEXT.md` and `ROADMAP.md` if ROADMAP has sibling (check pointer); commit/push pending.

## 5. Decisions & Rationale
- Publish signed release before QEMU smoke because qemu-smoke downloads a public release by tag; draft releases are not fetchable.
- Keep old v0.1/v0.2 releases as historical; v0.2.1 is the acceptance-passed foundation image.

## 6. Active Blockers
- None for pipeline. Remaining product work is roadmap scope, not pipeline failure.

## 7. Pending Work
1. Regenerate doc HTML siblings, commit/push log/doc updates, verify CI green.
2. Remaining Roadmap items: installed-USB installer validation, Secure Boot/UKI/MOK end-to-end, partition/dm-verity/persistence GUI, egress/netns/nftables, full GUI/apps, Android/container builds, physical hardware validation.

## 8. Full Context Dump
- Acceptance smoke result JSON:
  `{'direct': {'debian_trixie': True, 'live_cmdline': True, 'live_rootfs': True, 'all_core_tools': True, 'boot_state_ephemeral': True, 'ipv6_denied_default': True, 'dns_quad9_default': True, 'airgap_isolated': True, 'persistence_luks_btrfs': True, 'profile_packages': True, 'lightdm_enabled': True}, 'uefi': {'alive_before_quit': True, 'screenshots': 7 nonblank}}`
- GitHub PAT was briefly expanded into commands-log by unquoted heredoc; push protection blocked; redacted 2 matches, amended commit to `eab1b00`, pushed clean. Do NOT print token; recommend user rotate PAT as hygiene.

## 9. Next Agent Handoff Message
Regenerate HTML siblings for PROJECT_CONTEXT/ROADMAP, run docs check, commit/push docs+logs, verify CI. Then ask user which Roadmap phase to implement next; do not mount external storage or perform destructive device operations without explicit consent.
