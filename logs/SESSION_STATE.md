# Session State — 2026-12-28T00:30:19+05:30

## Timestamp
2026-12-28T00:30:19+05:30

## Current Objective
Finalize commit/push and direct full-ISO republish of `v0.1.0-core` using conditional direct/chunked release publishing.

## Discovered Facts
- GitHub release assets are limited to 2 GiB; default direct threshold is `AI_PENDRIVE_CHUNK_MIB=1900`.
- Published `v0.1.0-core` was recreated with hosted assembly run `52154907010` from commit `05d05ce`.
- Published direct asset: `ai-pendrive-0.1.0-core-amd64.iso`, 963,864,576 B, SHA256 `282bdf002b0f7834baf30c943a2d9ee930669ed44422f09381d00f8e75074842`; published `2026-12-27T18:56:23Z`.
- Release manifest is `delivery: direct` with one chunk entry naming the ISO; release has `manifest.json`, `SHA256SUMS`, `SHA256SUMS.sig`, and the ISO only.

## File Changes
- Commit `05d05ce` pushed to `main`: conditional direct/chunked publishing across split/join/upload/mirror scripts, workflows, docs, and logs.
- `HANDBOOK.md`: corrected `verify-release.sh` usage to `--dir <release-dir> --iso <iso-file>`.
- `PROJECT_CONTEXT.md`: updated published release asset name/hash and direct delivery state.
- `logs/CHANGELOG.md`, `logs/Action-History.md`, `logs/Audit-CHANGELOG.md`, `logs/commands-log.md`, `logs/SESSION_STATE.md`: recorded commit, CI, assembly, verification, signing, and publication.

## Decisions & Rationale
- Deleted the old `v0.1.0-core` release and tags before rerunning assembly so no obsolete `.part.000` asset or stale signature remained.
- Used a fresh `assemble-release-0.1.0-core` tag at HEAD because tag-push triggers work with the available PAT (workflow dispatch returns 403).
- Downloaded the 919 MiB ISO to `/var/tmp` (root filesystem has space) because `/tmp` is a 1 GiB tmpfs.

## Active Blockers
- None; final docs/log updates pending commit/push.

## Pending Work
- Commit and push final release-state documentation/log updates if required.
- Future hosted builds will automatically publish direct ISO when <=1900 MiB.

## Full Context Dump
- CI run `52154812773` on `05d05ce` passed.
- Assembly run `52154907010` passed in 2m10s; new direct draft had ISO + manifest + SHA256SUMS, no chunks.
- Local full ISO checksum verification passed; ISO 9660 volume ID `AI_PEND_0_1_0`; signature verification passed after publish.
- Existing `build-0.1.0-core` draft remains chunked and untouched.

## Next Agent Handoff Message
Verify `git status` is clean after final log commit; use release URL https://github.com/octal-illumination/ai-pendrive/releases/tag/v0.1.0-core for published direct ISO.
