# Session State — 2026-12-28T00:08:52+05:30

## Timestamp
2026-12-28T00:08:52+05:30

## Current Objective
Implement and verify conditional direct/chunked release publishing for ai-pendrive.

## Discovered Facts
- GitHub release assets are limited to 2 GiB; repo uses `AI_PENDRIVE_CHUNK_MIB` default 1900 MiB as safe threshold.
- Existing published `v0.1.0-core` is a valid one-chunk release (963,864,576 B ISO) and was left unchanged.
- Direct mode uses one manifest chunk whose name equals the ISO; fetch/verify/join and signing paths remain compatible.

## File Changes
- `scripts/build/split-artifact.sh`: conditionally publish direct when size <= limit, otherwise chunk; emit `delivery`, `chunk_count`, cleanup stale metadata/signature.
- `scripts/build/common.sh`: added `split_limit_mib()`; kept `split_limit_bytes()`.
- `scripts/ci/release-asset-paths.sh`: new manifest-driven asset path selector.
- `.github/workflows/{build-core,build-profiles,assemble-release}.yml`: select assets from manifest and guard non-empty list.
- `scripts/ci/upload-release-dir.sh`, `scripts/ci/sync-gdrive-release.sh`: upload/mirror manifest-listed assets.
- `scripts/build/join-artifact.sh`: safe direct single-asset verification.
- `scripts/backup/copy-compress.sh`: log source size (clears shellcheck warning).
- Docs/HTML: `HANDBOOK`, `SPECIFICATION` (LL-024), `ARCHITECTURE`, `PROJECT_CONTEXT`; mirrored logs updated.
- Script comments updated for direct/chunked behavior.

## Decisions & Rationale
- Kept schema 1 and reused `chunks` as a one-entry list in direct mode so existing fetch/verify consumers need minimal changes.
- Threshold uses safe 1900 MiB default below GitHub's 2 GiB per-asset cap; configurable via `AI_PENDRIVE_CHUNK_MIB`.

## Active Blockers
- None for local implementation. Changes are uncommitted/unpushed pending commit/push approval.

## Pending Work
- Optionally commit and push changes to trigger fresh CI/release run.
- Optionally republish existing `v0.1.0-core` in direct mode; not done because signed release already published.

## Full Context Dump
- Tests passed: direct/chunked join, local fetch, fake-GitHub streaming fetch, signature verification, stale-sig cleanup, shellcheck (clean), Python compile, tracked secret audit, docs HTML check.
- Existing `v0.1.0-core` remains chunked by design.

## Next Agent Handoff Message
Review `git diff` in project root; if user approves commit/push, commit all modified/added files and run CI. Do not republish `v0.1.0-core` unless explicitly requested.
