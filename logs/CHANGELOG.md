# ai-pendrive — Change Log

> **Note:** All documentation and code in this project are purely AI-generated.

## 2026-12-27T03:05:00+05:30 — Core docs and scaffold implemented
- Created `SPECIFICATION.md`, `HANDBOOK.md`, `PROJECT_CONTEXT.md`, `ROADMAP.md`.
- Updated `ARCHITECTURE.md` status and moved open decisions/gates to SPEC/ROADMAP references.
- Created directory scaffold under auto/config/runtime/providers/profiles/assets/scripts/testbed/docs.
- Added project `.gitignore`, `logs/` ledgers, and runtime log subdirectories.
- No image build, signing, partitioning, or USB write was performed.

## 2026-12-27T03:05:00+05:30 — Documentation validation
- Regenerated all five project HTML siblings after doc wording/line-count fixes.
- Verified generator `--check` and doc-zone equality diff; updated line counts and typo scan.

## 2026-12-27T04:45:00+05:30 — Requirements expansion implemented
- Updated `ARCHITECTURE.md`, `SPECIFICATION.md`, `HANDBOOK.md`, `ROADMAP.md`, `PROJECT_CONTEXT.md` for: no irssi; Signal installed + Mattermost in chooser; Okular; full GUI/TUI tools catalog (`TOOLS-AND-APPLICATIONS.md`); QEMU/KVM VMs (Windows/Linux/Android/Hackintosh, user-supplied media, internal/external/pendrive storage, kernel/libvirt/OVMF/swtpm requirements); Wine/Proton/Bottles/Lutris compatibility; confirmed Quad9 default DNS, both Tor/VPN directions, VSCodium + VS Code side by side, Free default window mode.
- Added `TOOLS-AND-APPLICATIONS.md` (+ HTML sibling) cataloging text/doc/image/video/music/file managers/TUI/GUI tools.
- Generated `config/chooser/applications.html`, `.csv`, `.xlsx` and added `scripts/generate-chooser-assets.sh`, `generate-chooser-html.py`, `generate-chooser-xlsx.py`.
- Added `assets/wallpapers/README.md` for shared wallpaper folder.
- Updated `ROADMAP.md` phases and acceptance gates (GUI parity, DNS policy, VPN-over-Tor, mounts, chooser/wallpapers/window modes, sharing/remote, VMs/compat, dev toolchains).
- Regenerated all project HTML siblings; chooser script syntax and CSV/XLSX integrity verified.
- Updated `linux/PROJECT_CONTEXT.md` and root `PROJECT_CONTEXT.md` + HTML siblings to reflect catalog/chooser/scaffold state.
- No image build, VM boot, package install, key operation, partition change, or USB write performed.

## 2026-12-27T04:45:00+05:30 — Catalog/chooser asset validation
- `python3 -m py_compile` on chooser generators, `bash -n` on shell generator, CSV parse (122 rows x 8 cols), XLSX zip integrity; removed generated `scripts/__pycache__`.
- Sanctioned generator produced all six project HTML siblings; `--check linux` passed; doc-zone equality diff clean for root docs and `TOOLS-AND-APPLICATIONS.html`.

## 2026-12-27T15:36:12+05:30 — Progress dashboard overall ETAs
- Updated `scripts/backup/progress.py`: upload line now shows both current-chunk ETA and whole-upload overall ETA (average completed-chunk throughput).
- Added overall verification ETA for external volume and gdrive verify phases, covering remaining chunk checks plus the final global raw-sha256 pass; global-phase ETA uses measured verify throughput and elapsed global-pass time.
- Verified `py_compile`, live `progress.py --once` (chunk ETA + overall ETA), and synthetic chunk/global verify render tests; no backup/upload/device operation performed.

## 2026-12-27T15:36:12+05:30 — Project context refresh
- Updated `PROJECT_CONTEXT.md` key file map, active features, active backup status, and last-updated timestamp; regenerated sanctioned HTML sibling.

## 2026-12-27T15:52:22+05:30 — Session state refresh
- Refreshed `logs/SESSION_STATE.md` with current backup progress (17/115 chunks), updated ETA behavior, VM inventory, git credential status, and pre-build handoff state; added AI-generated disclaimer.

## 2026-12-27T16:02:50+05:30 — Standalone Git repo, feasibility check, and git boundary decision
- Checked build feasibility in current Fedora 42 Qubes AppVM: no KVM/nested virt, 9 GiB RAM, 17G free persistent `/home`, 72G free volatile `/`, rootful podman 5.8.2 with no images, QEMU 9.2.4 + edk2-ovmf present, swtpm absent — full Phases 1–6 build/KVM gates not feasible here; minimal Phase 1 container build only potentially feasible; build not started.
- Initialized standalone Git repository (`main`) and created private GitHub repo `<owner>/ai-pendrive`; added remote `origin` (HTTPS, no token embedded).
- Expanded `.gitignore` for `tmp/`, key/env/secret patterns, Python cache, and disk/VM images; verified backup work dir and runtime logs are ignored; secret-pattern scan of candidates clean.
- Updated `SPECIFICATION.md` git boundary/open decision, `ROADMAP.md` git boundary checkbox, and `PROJECT_CONTEXT.md` build feasibility/git state; regenerated their HTML siblings.

## 2026-12-27T16:07:40+05:30 — Initial private GitHub push verified
- Committed 78 files as `<old-commit>` (initial commit) and pushed `main` to private `<owner>/ai-pendrive` using transient `GIT_ASKPASS` (helper deleted).
- Verified GitHub reports `isPrivate=true`, default branch `main`; no secrets/tmp/runtime artifacts tracked.

## 2026-12-27T18:42:07+05:30
- Logged feasibility analysis/proposal for public GitHub Actions split build, gdrive-crypt backup, and signing-key architecture; no implementation changes performed.

## 2026-12-27T20:18:19+05:30 — Backup progress recovery + resumable gdrive verification
- Fixed `scripts/backup/progress.py` NameError (`ROOT` undefined): added auto-discovery of active work dir, external-volume destination, remote from `upload.log`, and raw total from `raw-image.size`.
- Made `verify-gdrive.sh` resumable: skips chunks already logged verified (115/115), verifies remaining chunks, logs `hash_pass` marker, guards against duplicates with `flock`, and records the global raw sha256 pass.
- `progress.py` now auto-starts pending Passport/gdrive verification when launched (unless `--no-autostart` or root), reports global-pass ETA, and matches processes by script argv rather than arbitrary shell command text.
- Updated backup shell scripts to share `resolve-paths.sh` path auto-discovery; no hardcoded user/drive paths.
- Started gdrive verification (115 cached chunks, global raw sha256 over 61.5 GB running) and detached watcher to run `finalize.py` on `VERIFY OK`.

## 2026-12-27T20:58:26+05:30 — Separate chunk vs overall progress/ETA in dashboard
- Reworked `scripts/backup/progress.py` verification display into distinct `verify chunks` (count/bytes, chunk-phase ETA) and `verify overall` (chunk checks + global raw hash, combined progress/ETA) rows.
- Global pass progress now tracks sequential chunk position + current chunk raw bytes, giving honest global percentage and ETA instead of showing chunk progress as 100% with an unrelated ETA.
- Split upload display into `upload chunks` (count/current-chunk ETA) and `upload overall` (bytes/overall ETA).

## 2026-12-27T21:36:01+05:30 — Public GitHub CI/release pipeline scaffold, signing keys, and hygiene fixes
- Added public-repo GitHub Actions workflows: `.github/workflows/ci.yml` (syntax/shellcheck/secret audit/self-tests), `build-core.yml`, `build-profiles.yml`, `assemble-release.yml` (unsigned component/profile chunks, draft release uploads, assembly).
- Added modular <=150-line build/release/CI scripts under `scripts/build/`, `scripts/ci/`, `scripts/keys/`, plus `scripts/build-image.sh`, `scripts/sign-release.sh`, `scripts/verify-release.sh`, `scripts/fetch-image.sh`, `scripts/fetch-stream-repo.sh`, `scripts/write-usb.sh`.
- Added profile and core package-list placeholders under `config/package-lists/` and `profiles/*/packages.list.chroot`; public signing material in `config/signing/` (MOK cert, Ed25519 release pubkey, manifest); private keys/passphrases remain in gitignored `secrets/`; credentials backup archive uploaded to `gdrive-crypt:ai-pendrive/credentials/`.
- Improved `scripts/keys/audit-secrets.sh` path regex boundary to avoid false positives on prose (`root/home/state`) while still catching standalone personal paths; scrubbed personal paths/usernames from tracked logs and regenerated all HTML siblings.
- Verified shell/Python/YAML syntax, shellcheck (warnings clean), secret audit (--tracked), and split/sign/verify/join/fetch self-tests; no image build or release publish performed yet.

## 2026-12-27T21:45:10+05:30 — Tag-triggered GitHub builds + clean public repository recreation
- Replaced the previous public repository after discovering the pre-rewrite commit was still reachable by SHA immediately after force-push: repo made private, deleted, recreated empty, and pushed only the orphan clean commit (CI passed on `9f690c2`). Old SHA now returns `422 No commit found`.
- Added tag triggers to `.github/workflows/build-core.yml` (`build-core-*`), `build-profiles.yml` (`build-profiles-*`), and `assemble-release.yml` (`assemble-release-<version>-<profile>`) because the available PAT cannot call the Actions workflow-dispatch endpoint (HTTP 403).
- Added metadata-resolution steps so tag triggers derive version/profile while keeping `workflow_dispatch` inputs compatible.

## 2026-12-27T21:54:36+05:30 — Fix core build runner cleanup and update checkout action
- First tag-triggered core build run `52136116157` failed in `cleanup-runner.sh`: `rm: cannot remove '/usr/local/lib/android/sdk': Permission denied`.
- Updated `scripts/ci/cleanup-runner.sh` to skip cleanup when `/` has at least 30 GiB free, and to use `sudo rm -rf` with non-fatal removal otherwise.
- Updated `actions/checkout@v4` → `actions/checkout@v7` across all workflows to clear GitHub's Node.js 20 deprecation warning.

## 2026-12-27T21:58:14+05:30 — Fix personal-path audit in logs + make tag-triggered core build idempotent
- CI run `52137292575` failed personal-path audit because `logs/SESSION_STATE.md` contained an absolute `/home/<user>` worktree path; replaced with `~/Projects/...` and amended last commit to remove it from main history.
- Added existing-release check to `build-core.yml`: when draft release `build-<version>-core` already has `manifest.json`, a re-triggered tag run skips the rebuild instead of duplicating it.

## 2026-12-27T22:10:11+05:30 — Fix draft-release asset uploads and existing-release guard
- Found `github-release.sh` looked up releases via `GET /releases/tags/<tag>`, which returns 404 for draft releases. Each asset upload therefore created a new draft with an empty release ID, so no assets were attached despite "uploaded" logs.
- Changed `release_json()` to list `/releases?per_page=100` and select the newest matching `tag_name` (drafts included); added non-empty release ID guard. Verified with two test assets on one draft release, then deleted the test release.
- Fixed `build-core.yml` existing-release guard to use `gh release view <tag>` (works for drafts) instead of the tags API endpoint.
- Recreated the public repository from clean two-commit history after an amended commit's old objects remained reachable by SHA; forced local history rewrite removed accidental personal author metadata and absolute-path log line.

## 2026-12-27T22:23:54+05:30 — Fix immediate release ID resolution after draft creation
- First clean run failed because the releases-list endpoint is eventually consistent right after a draft is created, so the second lookup returned no id even though $GITHUB_TOKEN had just created the draft.
- `ensure_release()` now emits the id directly from the create response (or from the existing release), and `upload_asset()` uses that id for asset inspection/deletion/upload. Verified with a fresh two-file draft release: both assets attached to the same release; test release deleted.

## 2026-12-27T22:40:22+05:30 — Fix binary asset download Accept headers
- Assemble run 52141701293 downloaded release assets but got API JSON metadata instead of file bytes because `AUTH` already sent `Accept: application/vnd.github+json` ahead of the download's `Accept: application/octet-stream`; GitHub honored the first header.
- Added `AUTH_BIN` without Accept for binary downloads. Verified locally: downloaded `SHA256SUMS` (178 B) and `manifest.json` (607 B) are real file content and `sha256sum -c` validates manifest hash.

## 2026-12-27T22:42:58+05:30 — Install xorriso for GitHub ISO assembly
- Assemble run 52142906758 verified downloaded checksums and joined core bundle, then failed at `assemble-iso.sh`: missing required command `xorriso` on ubuntu-24.04 runner.
- Added an `Install ISO assembly tools` step to `assemble-release.yml` (`apt-get install xorriso`) before download/assemble.

## 2026-12-27T22:47:50+05:30 — Fix xorriso volume label warnings
- Assembly run 52143231217 succeeded and uploaded draft `v0.1.0-core` (ISO 963,864,576 B + manifest + SHA256SUMS), but xorriso warned `-volid` exceeded 16 chars for Joliet and contained non-ISO9660 characters (dots in version).
- Changed `assemble-iso.sh` volume ID to `AI_PEND_<sanitized version>`, uppercased and truncated to 16 chars (`AI_PEND_0_1_0` for 0.1.0). Re-running assembly to confirm zero xorriso warnings and replace assets.

## 2026-12-27T23:04:24+05:30 — Published and signed v0.1.0-core release
- Re-ran hosted ISO assembly on commit `0a20d63`; GitHub run `52143831597` succeeded with zero xorriso warnings and refreshed draft `v0.1.0-core`.
- Downloaded all draft assets to persistent local storage and verified `sha256sum -c SHA256SUMS` (manifest.json and ISO chunk both OK); `file` reports ISO 9660 bootable volume `AI_PEND_0_1_0`.
- Signed `SHA256SUMS` locally with the Ed25519 release key via `scripts/ci/sign-published-release.sh v0.1.0-core --publish`, uploaded `SHA256SUMS.sig`, and published `v0.1.0-core`; verified the signature locally with `scripts/verify-release.sh --meta-only`.
- Updated `HANDBOOK.md` status, `PROJECT_CONTEXT.md` build state/features, `SPECIFICATION.md` LL-023, and `ROADMAP.md` minimal live-build checkbox; regenerated HTML siblings.

## 2026-12-28T00:08:52+05:30 — Conditional direct/chunked release publishing
- `scripts/build/split-artifact.sh` now publishes artifacts <= `AI_PENDRIVE_CHUNK_MIB` (default 1900 MiB) directly as one asset; larger artifacts remain `.part.NNN` chunks. Manifests add `delivery` and `chunk_count`; direct manifests list the ISO itself as the one chunk so verify/fetch/sign paths stay unified.
- Added `scripts/ci/release-asset-paths.sh` to select assets from manifest chunk names; updated upload workflows, `upload-release-dir.sh`, `sync-gdrive-release.sh`, `join-artifact.sh`, and fetch/verify comments for direct or chunked assets. `split-artifact.sh` removes stale `SHA256SUMS.sig` on republish.
- Removed an unused `EXPECT_SIZE` shellcheck warning in `scripts/backup/copy-compress.sh` by logging source size.
- Updated `HANDBOOK.md`, `SPECIFICATION.md` (LL-024), `ARCHITECTURE.md`, and `PROJECT_CONTEXT.md`; regenerated HTML siblings. Existing published `v0.1.0-core` remains a valid one-chunk release.
- Verified direct and chunked local and fake-GitHub streaming fetch, join, signature verification, asset selection, syntax/shellcheck, Python compile, repository audit, and docs `--check`. Updated release body text to mention direct-or-chunked unsigned artifact builds.


## 2026-12-28T00:29:12+05:30 — Commit direct-publishing change and republish v0.1.0-core as full ISO
- Committed and pushed conditional direct/chunked publishing changes to `main` as `05d05ce`; CI passed.
- Deleted the old chunked `v0.1.0-core` release/tag and re-ran hosted assembly via a fresh `assemble-release-0.1.0-core` tag push (run `52154907010`, success).
- Verified the new draft assets: single direct ISO `ai-pendrive-0.1.0-core-amd64.iso` (963,864,576 B, SHA256 `282bdf002b0f7834baf30c943a2d9ee930669ed44422f09381d00f8e75074842`), `manifest.json` (`delivery: direct`), and `SHA256SUMS`; downloaded full ISO and confirmed `sha256sum -c` plus bootable ISO 9660 `AI_PEND_0_1_0`.
- Signed metadata locally, uploaded `SHA256SUMS.sig`, republished `v0.1.0-core`, and verified signature with `scripts/verify-release.sh --dir ... --meta-only`.
- Corrected `HANDBOOK.md` verify command syntax and updated `PROJECT_CONTEXT.md`, session state, and ledgers; regenerated HTML siblings.

## 2026-12-28T03:36:00+05:30 — Add hosted GitHub Actions QEMU smoke workflow
- Added `.github/workflows/qemu-smoke.yml` (manual `workflow_dispatch`): validates inputs, installs QEMU/OVMF/Pillow/OCR tools, enables `/dev/kvm` when available, downloads/verifies the published release via `fetch-image.sh --stream`, runs `testbed/run-qemu-smoke.py` in direct/UEFI/all mode, OCRs UEFI screenshots for Debian live boot markers, and uploads artifacts for 7 days with read-only permissions and no signing secrets.
- Added modular QEMU smoke harness in `testbed/` (`run-qemu-smoke.py`, `qemu_serial_smoke.py`, `qemu_uefi_smoke.py`), each under 150 lines.
- Updated `HANDBOOK.md`, `SPECIFICATION.md` (LL-025), `PROJECT_CONTEXT.md`, and session state; regenerated HTML siblings via the workspace docs generator.
- Verified `bash -n`, `shellcheck`, relaxed `yamllint` (new workflow clean), Python compile and harness `--help`, and docs `--check`; fixed a trailing-whitespace issue in `logs/commands-log.md`.

## 2026-12-28T03:39:30+05:30 — Commit and push QEMU smoke workflow
- Committed the hosted QEMU workflow, testbed harness, docs/HTML, and logs as `c8c8ed6` ("Add hosted GitHub Actions QEMU smoke test"); pushed `main` to `origin/main` (`9681236..c8c8ed6`).
- Updated session state and ledgers to record the pushed commit and pending manual workflow dispatch.

## 2026-12-28T03:57:18+05:30 — Fix CI personal-path audit failure
- Sanitized absolute workspace paths in `logs/commands-log.md` to `~/Projects/`; tracked audit now passes.
- Rewriting local commits so history contains no flagged paths, then force-pushing `main` with lease and monitoring GitHub Actions CI.

## 2026-12-28T04:02:51+05:30 — CI restored green after personal-path sanitization
- Force-pushed rewritten commit `b98f009` with sanitized `logs/commands-log.md`; local `audit-secrets.sh --tracked` and `--history` both pass.
- GitHub Actions CI run 12 on `b98f009` completed successfully (https://github.com/octal-illumination/ai-pendrive/actions/runs/52181622812).

## 2026-12-28T04:59:24+05:30 — Enable repository_dispatch fallback for QEMU smoke
- Verified `~/.keys/github` authenticates as `octal-illumination`, but `workflow_dispatch` returns HTTP 403 because the fine-grained token lacks `actions:write`.
- Added `repository_dispatch` event type `qemu-smoke` to `.github/workflows/qemu-smoke.yml` with client payload defaults and mode validation, preserving manual `workflow_dispatch` inputs.

## 2026-12-28T05:23:50+05:30 — Fix UEFI QEMU smoke harness boot and screenshot race
- Run 52188555024 failed after direct checks passed: UEFI stayed at the Debian boot menu and screenshots were left as `uefi-*.ppm` because `screendump` file creation was checked immediately after the monitor prompt.
- `testbed/qemu_uefi_smoke.py`: send Enter to the firmware boot menu during startup, poll for complete PPM writes before converting to PNG, and remove PPM only after successful conversion.
- `.github/workflows/qemu-smoke.yml`: OCR accepts PNG or PPM frames, fails when no screenshots exist, and uses strict boot markers (`login:`, `linux version`, `systemd`) that the boot menu cannot satisfy.

## 2026-12-28T05:37:33+05:30 — Hosted QEMU smoke run 52191057618 passed
- Dispatched `qemu-smoke` on `v0.1.0-core` at `e6ccb15`; workflow run 52191057618 completed successfully.
- Hosted runner had KVM: direct checks (`debian_trixie`, `live_cmdline`, `live_rootfs`, `all_core_tools`) all true; UEFI run was alive before quit with 7 nonblank PNG screenshots at 60–420s; OCR detected `debian login: user (automatic login)`, `Linux debian 6.12.122+deb13-amd64`, and shell prompts, matching the strict boot markers.
- Updated `PROJECT_CONTEXT.md`, `HANDBOOK.md`, `SPECIFICATION.md` (LL-026) and regenerated their HTML siblings; `generate-docs-html.sh --check .` passed.
- Updated `logs/SESSION_STATE.md` with final successful-run facts and handoff instructions.

## 2026-12-28T05:39:53+05:30 — CI validation of QEMU smoke documentation update
- Push of docs commit `4858800` triggered CI run 52192716286; validate job completed success.
- Recorded final successful run details in `logs/SESSION_STATE.md`; committed log sync.


## 2026-12-28T23:41:53+05:30 — Add pinned isolated Debian 13 build environment
- Added `build-env/Containerfile` (digest-pinned Debian 13 base with build toolchain), `build-env/SNAPSHOT` (`20261227T000000Z`), and `build-env/debian.sources.in` (snapshot main/updates/security).
- Added `scripts/build/run-in-build-env.sh` to build/cache the pinned image and run local/CI commands inside it; `build-rootfs.sh` now passes snapshot mirrors to `lb config`; `config/apt/apt.conf` permits pinned snapshot Release files after expiry.
- Updated `build-core.yml` and `build-profiles.yml` to use the shared wrapper (and wrapped long YAML lines), plus HANDBOOK, SPECIFICATION, ARCHITECTURE, PROJECT_CONTEXT, and ROADMAP checkbox; regenerated HTML siblings.
- Verified bash syntax, shellcheck, yamllint, YAML parse, docs HTML check, and secret/personal-path audits. No container build/image build was executed without explicit build consent.

## 2026-12-28T23:43:44+05:30 — CI passed for pinned build environment
- Pushed build-environment commit `a6f8a6c`; GitHub Actions CI run `52355435916` completed success.

## 2026-12-29T01:11:16+05:30 — Status audit of CI, QEMU smoke, and published core ISO
- Verified latest CI runs success through `755cf70`; QEMU smoke run `52191057618` success; release `v0.1.0-core` contains direct ISO `ai-pendrive-0.1.0-core-amd64.iso` (963,864,576 B), `manifest.json`, `SHA256SUMS`, and `SHA256SUMS.sig`.
- Recorded that the published ISO is a real bootable core baseline (37-package `core.list.chroot`) but not the full discussed product; Phase 1-6 feature work remains per `ROADMAP.md`.

## 2026-12-29T02:41:43+05:30 — Phase 1 integrity, boot-signing, and persistence helpers
- Added helper scripts: `make-verity.sh` (live-boot dm-verity hash tree, bare-hex roothash, optional PKCS#7 root-hash signature), `sign-boot.sh` (MOK PE/COFF signing with sbverify check and `boot-signatures.json` manifest), and `make-persistence.sh` (explicit-target LUKS2 authenticated integrity + Btrfs subvolumes `@`, `@home`, `@state`, `@snapshots`).
- Wired `assemble-iso.sh` to generate verity sidecars, include public MOK enrollment media under `/live/mok/`, and when local signing material exists sign kernel/UKI + roothash and add `dm-verity-enforce-roothash-signature` to GRUB kernel lines; unsigned hosted builds omit signatures/enforcement.
- Added `config/mok/ENROLL.txt`; enabled `--uefi-secure-boot enable` in `build-rootfs.sh`; added `cryptsetup-bin`, `sbsigntool`, `openssl` to build tools and release workflow.
- Added offline stub tests `testbed/test-phase1-helpers.sh` and `testbed/test-assemble-iso.sh`; wired both into `.github/workflows/ci.yml`.
- Updated `ARCHITECTURE.md`, `SPECIFICATION.md` (LL-027), `HANDBOOK.md`, `ROADMAP.md`, and `PROJECT_CONTEXT.md`; regenerated their HTML siblings via workspace docs generator.
- Verified `bash -n`, `shellcheck -S warning`, YAML parse, yamllint clean on changed workflows, docs `--check`, both offline test suites, and repository secret/path audits. No full image build, ISO assembly, partition, mount, or USB write was run.

## 2026-12-29T02:49:58+05:30 — Phase 1 helpers pushed; CI passed
- Pushed `7b2d211` to `origin/main`; GitHub Actions CI run `52387578682` completed success.
- Updated session state to record push and CI result.

## 2026-12-29T05:00:41+05:30 — Runtime helper suite, boot menu, shared virtualization/build/Android layers
- Completed in-progress runtime helpers under `config/includes.chroot/usr/local/bin/ai-*` + `usr/lib/ai-pendrive/common.sh`: vault (OpenSSL AES-256), DNS profiles, boot setup/persistence, mount, run/browser, chooser, wallpaper, net (direct/airgap/Tor/VPN minimal), control/tray, shell, share, compat, remote, VM, and autostart/firstboot helpers.
- Added static boot configuration under `config/includes.chroot/etc/` (IPv6 deny sysctl, NetworkManager/systemd-resolved defaults, lightdm autologin, sudoers, `ai-boot-setup` unit, autostart entries), wallpaper asset, desktop entries, and live-build hook `config/hooks/live/0100-ai-defaults.hook.chroot` (fish default/config, user groups, sudoers 0440, service enable/disable).
- Added `scripts/build/inject-boot-menu.py` and wired it into `assemble-iso.sh`; updated `build-rootfs.sh` to append shared layers from `profiles/shared/`: `virtualization` (QEMU/KVM x86/ARM/RISC-V, qemu-user, libvirt, virt-manager/virtinst/virt-viewer, SPICE, OVMF/OVMF-IA32, swtpm-tools, libguestfs, osinfo, dnsmasq-base, xorriso/mtools/disk tools), `live-build-tooling` (clang/LLVM/LLD, kernel headers/source, debootstrap/mmdebstrap/pbuilder/sbuild/live-build, rpm/rpm2cpio, bmake, sparse, coccinelle, grub/syslinux tools), and `android-dev` (SDK meta/build-tools/platform-tools, adb/fastboot, aapt/apksigner/zipalign/aidl/apktool, JDK, Gradle, Kotlin).
- Fixed `profiles/android` package names (`adb`/`fastboot`/`android-sdk*` instead of nonexistent `android-tools-*`); validated all core/shared/desktop-xfce packages against the pinned snapshot `Packages` index. `hyprland` is absent from Debian trixie and remains a known issue in the `desktop-hyprland` skeleton.
- Improved `ai-vm` to `check|list|start|stop|manager|create|android`: reports KVM/QEMU/libvirt/OVMF/swtpm readiness, launches user-supplied ISOs via `virt-install` on `qemu:///session` with UEFI/virtio/SPICE into already-available storage, and reports/launches installed Android emulator AVDs; hook disables libvirtd/virtlogd/virtlockd auto-start.
- Fixed runtime helper issues: sibling command lookup in `ai-run`/`ai-browser`/`ai-stick`/`ai-tray`/`ai-firstboot`, `lsblk -P` parsing in `ai-mount` for unmounted devices, env-overridable paths in `ai-boot-setup`/`ai-dns`, and test stub destination so `test-runtime-helpers.sh` never writes into the source tree.
- Expanded `testbed/test-runtime-helpers.sh` coverage (vault, DNS, chooser, run, mount, wallpaper, boot modes/overrides, VM helper) and wired it into `.github/workflows/ci.yml`; CI now validates all shell/python sources under scripts/testbed/config helpers. Updated `testbed/test-assemble-iso.sh` to assert boot-menu injection.
- Made `testbed/qemu_direct_checks.py` profile-aware (core/virtualization/dev/android/desktop-xfce package checks, VM helper in tool list, partprobe/udevadm settle before LUKS2/Btrfs smoke); `qemu-smoke.yml` now requires KVM for acceptance runs and passes `--profile`; wrapped long lines for yamllint.
- Updated `ARCHITECTURE.md`, `SPECIFICATION.md` (LL-025/LL-028), `HANDBOOK.md`, `TOOLS-AND-APPLICATIONS.md`, `PROJECT_CONTEXT.md`, `ROADMAP.md`; regenerated HTML siblings via sanctioned script; updated logs. No image build, ISO assembly, partition, mount, USB write, or push executed.

## 2026-12-29T06:32:30+05:30 — Optional software repository profiles and isolated build tooling
- Added `/usr/share/ai-pendrive/repos/` profiles and documentation: official Debian `trixie-backports` (enabled by default; provides Hyprland `0.55.2+ds-1~bpo13+1` and matching packages for `desktop-hyprland`), official Qubes OS 4.3 Debian trixie domU apt repo (disabled by default; official key dereferenced at `usr/share/keyrings/ai-qubes-os.gpg`, fingerprint `1B496066C096FE93D4CF0A6E720415900AB8C804`, InRelease signature verified), Google Android cmdline-tools (`commandlinetools-linux-17093898_latest.zip`, SHA-1 `004febf4fc1c08a429c3a8bb9811ce5b48c69652` from Google XML), Fedora 44 `mock` Podman container (digest-pinned official image, `--privileged` per Fedora docs), Gentoo stage3 Catalyst container (official digest-pinned `stage3` + `dev-util/catalyst`), and builtin kernel checkpatch extracted from Debian `linux-source`.
- Added `usr/lib/ai-pendrive/repo-common.sh`, CLI `ai-repo` (`list/show/status/enable/disable`, explicit risk confirmation, signed apt source/state management), wrappers `ai-checkpatch`, `ai-mock`, `ai-catalyst`, default `etc/apt/sources.list.d/ai-repo-debian-backports.sources`, and GUI/TUI integration in `ai-control` (Software repositories / option 10) with `ai-repo show` + confirmation before high/medium-risk enable.
- Updated build/runtime integration: `desktop-hyprland` adds `xdg-desktop-portal-hyprland`, `hyprpaper`, `xdg-desktop-portal-gtk`, `xwayland`; `build-rootfs.sh` passes `--backports true` for that profile; build hook strips `-backports` snapshot entries from runtime `/etc/apt/sources.list` and extracts `checkpatch.pl`/`spelling.txt`/`const_structs.checkpatch`; `core.list.chroot` adds `debian-archive-keyring` + `unzip`; shared virtualization adds Podman/Buildah/Skopeo/Distrobox/bubblewrap/slirp4netns/rootlesskit/fuse-overlayfs/uidmap/catatonit; live-build-tooling adds `perl`; `ai-vm android` searches `/opt/ai/tools/android-sdk`.
- Added `testbed/test-repo-tools.sh` (metadata/defaults, apt signed source/disable, Qubes key presence, checkpatch wrapper, mock/Catalyst Podman command construction, Google SDK stub download/verify/extract/disable, Hyprland/backports assertions); updated `.github/workflows/ci.yml` to syntax-check `config/includes.chroot/usr/lib` and run the new test.
- Updated `HANDBOOK.md`, `SPECIFICATION.md` (decision/rejected alternatives, LL-029, official refs), `ARCHITECTURE.md` (Section 10.5 + inventory/exclusions/tree), `TOOLS-AND-APPLICATIONS.md`, `ROADMAP.md`, `PROJECT_CONTEXT.md`; regenerated HTML siblings via sanctioned script.
- Verified `bash -n` all shell, `shellcheck -S warning`, `py_compile`, offline tests (phase1, assemble-iso, runtime, repo-tools), YAML parse, docs `--check`, doc-zone equality diff, and secret/path audits (`--tracked`, `--history`). No local image build, ISO assembly, partition/mount, USB write, or container image build run.

## 2026-12-29T06:37:10+05:30 — Optional repository integration pushed; GitHub Actions CI passed
- Committed and pushed `64c4b3a` (`build: integrate optional repositories and build tools`) to `origin/main`; this also pushed local commits `3df35e9` and `fcb84c4`.
- GitHub Actions CI run `52422196984` (workflow `CI`, validate job) completed success: shell/bash syntax incl. `usr/lib`, Python compile, secret/path audits, and offline phase1/assemble/runtime/repo-tools tests all passed in the hosted runner.
- No local image build, ISO assembly, partition/mount, USB write, container build, or release tag was created.

## 2026-12-29T08:07:26+05:30 — Research Q&A: kernel/modules audit, software group chooser, install-to-USB feasibility, cloud build status
- Audited Debian 6.12.117 kernel config and live-boot initramfs hook; recorded supported module coverage and profile-specific kernel/firmware/dependency gaps.
- Documented existing 121-row chooser catalog limitation (no group/bundle selection, no package apply/build integration) and proposed software-group manifest + UI/CI selection.
- Researched install-to-USB options (`live-build --debian-installer live`, `debian-installer-launcher`, Calamares 3.3.14 in trixie snapshot, custom install script) and tradeoffs; no code/install action performed.
- Explained why only CI validation ran (no build/KVM smoke): explicit version/profile/tag consent needed, token lacks workflow_dispatch actions write, local build/KVM avoided by user constraint; existing release `v0.1.0-core` and old QEMU smoke status recorded.
- Logs updated only; no implementation changes or builds.

## 2026-12-29T09:31:26+05:30 — Kernel/hardware fixes, pre-build software selection, dual-mode installed USB, bounded logs, workflow dispatch
- Kernel/hardware: added `usr/share/ai-pendrive/kernel/required-config.txt` (130 options) + `usr/lib/ai-pendrive/check-kernel-config.sh` + build hook `0200-ai-kernel-check.hook.chroot`; added `etc/initramfs-tools/conf.d/90-ai-live.conf` (`MODULES=most`); added shared `profiles/shared/hardware-support.list.chroot` appended to every profile including core (full firmware/microcode, cryptsetup-initramfs, ntfs-3g/exfatprogs/fuse3/lvm2/mdadm, wireguard-tools/openvpn, perl, debian-installer-launcher, podman/buildah/skopeo/distrobox/rootless stack). Updated `ai-repo` fail-fast prerequisites (Podman for container profiles, Java for Google SDK, extracted checkpatch/perl for kernel-checkpatch; kernel-checkpatch default disabled).
- Pre-build software selection: added `config/chooser/software-catalog.json` (5 groups, 14 categories, 47 options/220 unique packages validated against pinned snapshot main+backports), `scripts/generate-software-chooser.py`, generated `config/chooser/software-groups.html` with checkboxes/Save JSON file picker/download, default `config/software-selection.json` (38 options -> 196 packages + kernel-checkpatch/fedora-mock repos), `scripts/build/resolve-selection.py`, build hook `0150-ai-selection.hook.chroot` (enables selected repo profiles), and `build-rootfs.sh` selection handling + legacy fallback; `desktop-hyprland`/selection backports flag.
- Dual-mode USB/logs: `build-rootfs.sh` now uses `--debian-installer live`; added `ai-stick install-usb`, `ai-install-usb.desktop`, `ai-control` install-to-USB entry, journald `90-ai-limits.conf` (256M/64M/7d), logrotate `ai-pendrive` (25M/3), tmpfiles `ai-pendrive.conf`, `ai-storage status|check|prune` (2GB min free; journal/log prune), `ai-boot-setup` installed-mode detection (`AI_MODE=installed`), `ai-control` Storage & logs menu.
- Workflows: added `repository_dispatch` events `build-core`, `build-profiles`, `assemble-release` (qemu-smoke already had one) with client_payload version/profile fallbacks alongside workflow_dispatch/tags; CI runs new `testbed/test-selection-and-kernel.sh`.
- Tests/docs: added `testbed/test-selection-and-kernel.sh`; extended `test-runtime-helpers.sh` (installed mode, ai-storage), updated `test-repo-tools.sh` (kernel-checkpatch default), `qemu_direct_checks.py` tools list; updated HANDBOOK, SPECIFICATION (decisions/LL-030..032), ARCHITECTURE (10.6/10.7), TOOLS-AND-APPLICATIONS, ROADMAP, PROJECT_CONTEXT, repo README; regenerated HTML siblings.
- Verification: shell/bash syntax, shellcheck, py_compile, YAML parse, all five offline test suites, docs `--check`/doc-zone equality, secret/path audits passed. No local image build or QEMU run yet; cloud build + KVM smoke next.

## 2026-12-29T09:55:00+05:30 — Fix build-env bootstrap certificate failure
- Cloud build runs `52446086206`/`52446087429` failed during `build-env/Containerfile` bootstrap: `debian:trixie-slim` lacks CA certificates, so HTTPS snapshot apt failed with `certificate verify failed`.
- Changed `build-env/debian.sources.in` URIs to signed HTTP snapshot sources for the initial container bootstrap (ca-certificates installed in same layer); live-build chroot uses HTTPS snapshot mirrors after ca-certificates is present.
- Re-running CI/cloud build + KVM smoke after push.

## 2026-12-29T10:10:00+05:30 — Fix kernel manifest NTFS requirement after real cloud build
- Second cloud build runs (`52446766745`/`52446767596`) passed build-env bootstrap and live-build package install, then failed in `0200-ai-kernel-check.hook.chroot` with `KERNEL_CONFIG_MISSING: CONFIG_NTFS_FS` (Debian 6.12.117 installed config differs from Salsa latest config used for pre-validation; NTFS is handled by ntfs-3g FUSE, not kernel driver).
- Removed `CONFIG_NTFS_FS` from `required-config.txt`; all other 129 required options passed in real image. Re-running CI/build/KVM smoke.

## 2026-12-29T10:25:00+05:30 — Make rootfs squashfs discovery robust; add file to build env
- Third cloud build runs (`52447758785`/`52447760165`) passed build env, kernel hook, package install, squashfs creation and ISO creation, but `build-rootfs.sh` failed checking hardcoded `binary/live/filesystem.squashfs` after live-build restored/moved the binary tree with `--debian-installer live`. Added search/fallback discovery of `*/live/filesystem.squashfs` and derived binary dir for core boot tar; added debug listing if truly missing.
- Added missing `file` package to `build-env/Containerfile` to remove `/usr/lib/live/build/installer_debian-installer: file: not found` warning during installer creation.

## 2026-12-29T10:50:00+05:30 — Extract squashfs/boot from generated ISO when live-build binary dir is unavailable
- Fourth cloud build attempt showed post-`lb build` work dir had no `binary/live/filesystem.squashfs` (and no matching binary dir under work dir) although live-build reported success and produced `live-image-amd64.hybrid.iso`. Added fallback: if `binary/live/filesystem.squashfs` is absent, extract the generated ISO with `xorriso -osirrox on -indev ... -extract /` into a temp dir, copy `live/filesystem.squashfs` to the bundle and (for core) copy boot contents excluding squashfs. Keeps primary fast path when binary dir exists.

## 2026-12-29T11:15:00+05:30 — Fix lost `cd "$WORK_DIR"` in build-rootfs subshell
- Fifth cloud build attempt revealed `ls $WORK_DIR` contained only `auto`/`config`: an earlier edit accidentally dropped `cd "$WORK_DIR"` from the build subshell, so live-build ran in repo root `/work` and outputs were not under `$WORK_DIR` (ISO created successfully elsewhere). Restored `cd "$WORK_DIR"` before `lb config`/`lb build`; added regression assertion in `testbed/test-selection-and-kernel.sh`.

## 2026-12-29T11:40:00+05:30 — Fix duplicate release race in github-release upload; repair core 0.2.0 release
- Assemble run `52460420880` failed downloading `build-0.2.0-core`: GitHub release-list eventual consistency caused `github-release.sh upload` (called `ensure_release` per asset) to create two draft releases with the same tag (one with `manifest.json`, one with `component-core.tar.zst`+`SHA256SUMS`).
- Fixed `github-release.sh`: `upload` now calls `ensure_release` once per batch and uploads all assets to that release id (`upload_asset_to`). Repaired existing `build-0.2.0-core`: moved `manifest.json` into release id `501910646`, deleted duplicate `501910622`; assets now manifest.json + SHA256SUMS + component-core.tar.zst (1,743,828,336 B). Re-triggering assemble.

## 2026-12-29T12:05:00+05:30 — Fix veritysetup unsupported `--batch-mode` option in ISO assembly
- Assemble run `52462486376` downloaded joined components, injected boot menu, then failed at `make-verity.sh`: Ubuntu `veritysetup` (cryptsetup) rejects `--batch-mode` (unknown option). Removed `--batch-mode` from `veritysetup format`; other options (`--hash`, `--salt`, `--uuid`, `--root-hash-file`) remain. Re-running assembly.

## 2026-12-29T17:34:22+05:30 — Fix direct QEMU smoke input flush after first sudo command
- QEMU smoke run 52510617284 booted the 0.2.0 desktop-xfce ISO to login and passed all pre-airgap checks, then timed out waiting for `__AI_SMOKE_END__`. Serial log showed the guest stopped right after `sudo ai-run --egress airgap` returned to the prompt; remaining smoke commands were never echoed/executed.
- Root cause: the harness sent the entire multi-line smoke script in one burst; sudo flushed the tty input queue, discarding the trailing lines. Changed `testbed/qemu_serial_smoke.py` to send one command line at a time and wait for the shell prompt after each line before sending the next.
- Re-running qemu-smoke workflow against v0.2.0-desktop-xfce after push.

## 2026-12-29T20:42:56+05:30 — Fix boot setup unit enablement and QEMU smoke checks
- Root cause 1 (direct smoke `boot_state_ephemeral=False`): `0100-ai-defaults.hook.chroot` ran one `systemctl enable ... lightdm.service systemd-resolved.service ... || true`; selection-built desktop/core images lacked `systemd-resolved` (and core lacked lightdm), so enable aborted before creating `ai-boot-setup.service` (and NetworkManager) wants symlinks; boot.env was never written. Replaced with a presence-guarded `unit_exists` loop: baseline required units (`ai-boot-setup.service`, `NetworkManager.service`, `systemd-resolved.service`) must exist and enable or build fails; `lightdm.service` enabled only when installed; libvirt services/sockets disabled only when present. Added `systemd-resolved` to `config/package-lists/core.list.chroot` so every profile ships the resolver stack expected by default NM/DNS config.
- Root cause 2 (airgap/persistence checks false): `testbed/qemu_direct_checks.py` `_block` matched `{NAME}_BEGIN__` while the guest script emits `__{NAME}_BEGIN__`; fixed regex to require the double underscore prefix. Added `testbed/test-qemu-checks.py` regression and wired it into CI.
- Root cause 3 (UEFI OCR failure on successful desktop boot): screenshot OCR read `Al Pendrive`/`Debian Live user`/`Applications` rather than literal `ai pendrive`; broadened workflow OCR markers to rendered desktop/user text while still requiring real Debian live content.
- Offline validation: bash -n, shellcheck (zero findings in modified hook), py_compile, new QEMU check test, all five existing offline tests, audits passed. Next: commit/push, wait CI, rebuild core + desktop-xfce components, assemble ISO, rerun KVM smoke.


## 2026-12-29T20:52:28+05:30 — Boot-setup/QEMU fixes committed and CI passed; next cloud acceptance rebuild
- Committed and pushed `9f6efe5` (`build: fix boot-setup unit enablement and QEMU smoke checks`) to `origin/main`; GitHub Actions CI run `52549961591` completed success (shell/python checks, audits, all offline suites including new `test-qemu-checks.py`).
- Updated `PROJECT_CONTEXT.md` build/known-issue state to mark `v0.2.0` as pre-fix; cloud rebuild for acceptance will use a new version label `0.2.1`.


## 2026-12-29T22:00:23+05:30 — v0.2.1 signed/published and KVM QEMU smoke acceptance pass
- Signed `SHA256SUMS` locally with the project Ed25519 key, published public release `v0.2.1-desktop-xfce`, and verified metadata with `scripts/verify-release.sh --meta-only`.
- First post-assembly QEMU smoke run `52559277963` failed at ISO download because the release was still a draft; after publish, re-dispatched KVM smoke run `52561186261` completed **success** on commit `eab1b00`.
- Direct mode results all true: Debian trixie, live cmdline/rootfs, core tools, ephemeral boot state, IPv6 denied by default, Quad9 DNS, airgap isolated, LUKS2/Btrfs persistence, profile packages, lightdm enabled. UEFI mode stayed alive with 7 nonblank screenshots; OCR detected Debian Live XFCE desktop/chooser markers. Artifact `qemu-smoke-52561186261-1` uploaded (1.19 GB, 7-day retention).
- Updated `PROJECT_CONTEXT.md` (build state/pending/known issues/connected targets) and `ROADMAP.md` Phase 1 milestone; regenerated HTML siblings. Remaining roadmap phases beyond Phase 1, installed-USB validation, Secure Boot end-to-end, and physical hardware validation stay pending.
- Security note: a commands-log entry accidentally expanded the GitHub PAT via unquoted heredoc; GitHub push protection blocked the push, the token was redacted from the file/commit (amended), and push succeeded clean. Token was not published to remote.


## 2026-12-29T23:09:25+05:30 — Boot state reporting, rescue/wipe behavior, persistence fixes, and write-usb safety
- `ai-boot-setup`: detects Secure Boot from EFI variables and signed dm-verity intent from the kernel command line; records `AI_SECURE_BOOT`/`AI_ROOT_INTEGRITY` in `/run/ai-pendrive/boot.env` and `/etc/ai-pendrive/boot-mode.env`; logs reduced-assurance warnings; masks NetworkManager/systemd-resolved/sshd/tailscaled/lightdm at runtime for Rescue mode; writes a non-destructive wipe-pending marker in Wipe mode (never auto-erases).
- `common.sh`, `ai-tray`, `ai-stick`: added `ai_assurance_state` and status output for secure boot, root integrity, and full/reduced assurance; tray warns on reduced assurance.
- `ai-persistence`: loads `/run/ai-pendrive/boot.env` so Snapshot mode mounts read-only, and resolves `/dev/disk/by-label/AI_PERSISTENCE` symlinks before strict partition validation.
- `scripts/write-usb.sh`: validates ISO SHA-256 before device access, resolves `/dev` paths, requires an entire disk/loop device with no mounted partitions, checks target capacity >= ISO, prints identity, and requires typed `WRITE <device>` confirmation unless `--yes-destroy-device` is supplied.
- `testbed/test-runtime-helpers.sh` / `testbed/test-phase1-helpers.sh`: added offline coverage for Secure Boot/efivar, full/reduced assurance, tray status, snapshot/rescue/wipe modes, and write-usb confirmation/hash/device refusals. All offline suites and secret audits pass.


## 2026-12-30T01:21:02+05:30 — v0.2.2 cloud build, signing, and KVM QEMU smoke acceptance
- Built `v0.2.2-core` and `v0.2.2-desktop-xfce` components (runs `52580206674`, `52580208576`), assembled ISO (run `52586473802`), signed/published release `v0.2.2-desktop-xfce`, and verified release metadata signature locally.
- First `qemu-smoke` runs `52588637979` and `52594295655` failed on direct checks because prompt-driven serial command delivery lost echo/marker lines after sudo calls (not a product regression; direct guest output showed airgap namespace `lo DOWN`, LUKS2/Btrfs format/unlock/lock all working). Added failure output printing (`8257930`) then transferred the smoke command block as a base64 script file (`8222032`) with offline coverage in `testbed/test-qemu-checks.py`.
- Final KVM QEMU smoke run `52598368171` on `8222032` passed: all direct checks true, UEFI alive with 7 nonblank screenshots, OCR detected Debian Live XFCE desktop/chooser. Logs saved under `logs/run/qemu-smoke-52598368171.log`.
- Updated ROADMAP (`v0.2.1`/`v0.2.2` smoke milestone; non-SB reduced-assurance item checked), PROJECT_CONTEXT, HANDBOOK, ARCHITECTURE, and logs.

## 2026-12-30T03:07:53+05:30 — Offline validation pass after v0.2.2 handoff
- Re-ran bash syntax checks, Python compilation, tracked/history secret audits, and all six offline testbed suites (QEMU checks, Phase 1 helpers, assembly, runtime helpers, repo tools, selection/kernel) — all passed.
- Regenerated all six doc HTML siblings via `generate-docs-html.sh`; `--check .` clean. No HTML diffs (already current).

## 2026-12-30T13:55:38+05:30 — Signed IPv6/MAC boot override tokens and runtime fail-closed enforcement

- `scripts/build/inject-boot-menu.py`: when local boot signing material is present, signs each `ai.ipv6=`/`ai.mac=` override token (RSA/SHA-256) and appends `ai.sig.<name>=<base64url>` to matching GRUB entries; accepts optional signing key/passphrase file. Unsigned builds omit signatures.
- `scripts/build/assemble-iso.sh`: passes signing key/passphrase to boot-menu injection only when signing is ready.
- `scripts/build/build-rootfs.sh`: embeds public `boot-signing-cert.pem` into `/etc/ai-pendrive/`.
- `config/includes.chroot/usr/lib/ai-pendrive/common.sh`: added `ai_verify_signed_token` (X.509 pubkey extraction + OpenSSL SHA-256 signature verification).
- `config/includes.chroot/usr/local/bin/ai-boot-setup`: accepts IPv6/MAC overrides only when a valid `ai.sig.*` signature verifies against the embedded certificate; unsigned/mismatched overrides are ignored with warnings and fail closed.
- Tests: `test-assemble-iso.sh` checks signed entries include `ai.sig.ipv6`/`ai.sig.mac` and unsigned builds omit signatures; `test-runtime-helpers.sh` covers valid signed overrides, unsigned rejection, and mismatched-signature rejection.
- Updated `ROADMAP.md`, `ARCHITECTURE.md`, `HANDBOOK.md`, `PROJECT_CONTEXT.md`; all six offline suites and shell/Python validators passed.

## 2026-12-30T14:05:23+05:30 — GitHub Actions CI green for signed boot overrides
- Commit `0dabaae` passed GitHub Actions CI run `52712492462`. Next remaining Phase 1 items: signed UEFI GRUB/UKI chain and MOK enrollment end-to-end, persistence partition ISO integration, full boot-mode QEMU validation, and complete build-image/verify-release/write-usb flow.

## 2026-12-30T15:25:59+05:30 — Phase 1 completion: signed UEFI/UKI chain, verity root, persistence partitioning

- Added `scripts/build/make-uki.sh` and `scripts/build/boot_profiles.py`; rewrote `scripts/build/inject-boot-menu.py` to build eight per-profile UKIs (Ephemeral/Persistent/Snapshot/Rescue/Wipe + IPv6/Stable MAC/Permanent MAC) with embedded `dm-verity-root-hash=filesystem.squashfs:<hash>` and inject GRUB `chainloader` menu entries.
- `scripts/build/assemble-iso.sh`: requires shim/GRUB EFI files, runs verity before UKI generation, signs only UKIs in signed local builds (leaving `/live/vmlinuz` unsigned so Secure Boot cannot bypass UKIs), embeds root hash/enforce flag/override signatures in signed UKI cmdlines, writes `/live/boot-menu.json`, and ships MOK cert/DER/ENROLL media.
- Added `scripts/build/partition-usb.sh` (GPT partition 2 type 8309 after ISO hybrid partition; LUKS2 hmac-sha256 integrity + Btrfs via `make-persistence.sh`) and wired `write-usb.sh --with-persistence rest|8G [--persistence-key FILE]` plus reachable interactive typed confirmation.
- `scripts/verify-release.sh`: verifies ISO size as well as hash against signed manifest. `make-uki.sh`, `partition-usb.sh`, `assemble-iso.sh`, `inject-boot-menu.py`, and `boot_profiles.py` all stay at or under 150 lines; `build-image.sh`/`verify-release.sh`/`write-usb.sh` remain under 150 lines.
- Build environment/workflow/core packages: added `systemd-ukify`, `systemd-boot-efi`, `gdisk` to container and assemble workflow; added `mokutil` and `efibootmgr` to core packages; `build-rootfs.sh` embeds DER cert and MOK enrollment text under `/etc/ai-pendrive/`; required kernel manifest now includes dm-verity secondary-keyring/MOK options (133 entries).
- Tests: expanded `testbed/test-assemble-iso.sh` (8 UKIs, signed-only UKIs, verity root hash/enforce flag/signatures in UKI cmdlines, chainloader menu, MOK media, unsigned baseline) and `testbed/test-phase1-helpers.sh` (write-usb persistence size validation, partition-usb negative safety, sign-release/verify-release hash/size tamper refusal). All six offline suites pass.
- Documentation: updated `ARCHITECTURE.md`, `SPECIFICATION.md` (LL-034), `HANDBOOK.md`, `ROADMAP.md` (all Phase 1 boxes checked), `PROJECT_CONTEXT.md`, and MOK enrollment text; HTML siblings regenerated via sanctioned script.


## 2026-12-30T15:56:13+05:30 — Phase 1 CI green and status reconciliation
- Commit `d6f1e66` (Phase 1 signed UKI/verity/persistence pipeline) pushed to `origin main`; GitHub Actions CI run `52727202572` completed success.
- Reconciled `PROJECT_CONTEXT.md` and `logs/SESSION_STATE.md` to remove stale Phase 1 pending statements, record the CI result, and state the remaining next step: explicit-consent cloud build + KVM QEMU smoke of the new pipeline.
- Offline test suites, syntax checks, secret/path audits, and documentation HTML validation had already passed; no source behavior changed in this log-sync step.


## 2026-12-30T17:31:28+05:30 — v0.2.3-desktop-xfce cloud build, signed release, and KVM smoke success
- Dispatched `build-core` (run `52732534671`, success) and `build-profiles` for `desktop-xfce` (run `52732538602`, success) for version `0.2.3` via `repository_dispatch` on HEAD `3fd4858`; both component builds passed.
- Assembled ISO via `assemble-release` run `52740162168` (success): `ai-pendrive-0.2.3-desktop-xfce-amd64.iso` split into 3 chunks; signed `SHA256SUMS` with project Ed25519 key, verified metadata locally, and published release `v0.2.3-desktop-xfce` (latest).
- ISO size 5,951,598,592 B; SHA256 `8883bad59f72de44411a3e9e8e0090aa28e8f839d7e7b7990c9e7000818e88a4`.
- Hosted KVM QEMU smoke run `52742146236` (mode `all`, `uefi_wait=420`) completed success: KVM acceleration confirmed; all 11 direct checks true; UEFI alive with 7 nonblank screenshots; OCR detected Debian Live XFCE desktop/chooser and AI Pendrive markers. Log saved to `logs/run/qemu-smoke-52742146236.log` (gitignored runtime log).
- Updated `PROJECT_CONTEXT.md`, `ROADMAP.md`, and `HANDBOOK.md` to record the new smoke-validated image and distinguish hosted unsigned baseline from pending physical Secure Boot/MOK signed-hardware validation.

## 2026-12-30T17:35:19+05:30 — Post-sync CI check
- GitHub Actions CI run `52745999617` completed success for commit `08b9463` (v0.2.3 cloud build/smoke log reconciliation).


## 2027-01-01T20:41:50+05:30 — Phase 2-5 runtime helpers, chooser integration, and offline verification
- Implemented/enhanced `ai-vault`, `ai-env`, `ai-mount`, `ai-stick`, `ai-tailscale`, `ai-storage`, `ai-dns`, `ai-net` (profiles/chains/WG import/leak checks), `ai-browser`, `ai-sharing`/`ai-share`, `ai-compat`, `ai-vm`, `ai-wallpaper`, `ai-window-mode`, `ai-boot-minimal`, `ai-chooser`, `ai-control`, `ai-tray`, `ai-shell`, `ai-agent`, `ai-app`, `ai-remote`; added shared libraries and default `/etc/ai-pendrive/dns.env`; expanded software catalog/selection and CI.
- Added `test-phase2-helpers.sh` through `test-phase5-helpers.sh`; all CI offline suites (shell syntax, py_compile, secret/history audits, QEMU checks, assembly, runtime, repo tools, selection/kernel) pass locally and shellcheck reports no warnings.
- Updated ROADMAP/PROJECT_CONTEXT and regenerated HTML siblings; unchecked items are limited to external package presets/verification and manual physical hardware validation.

## 2027-01-01T23:48:06+05:30 — GitHub Actions CI verified green
- CI run `53156961195` on commit `bcd3fb9` completed `success` for the Phase 2-5 runtime/chooser implementation.

## 2027-01-02T00:23:22+05:30 — CI verified for log-sync commit
- CI run `53179386378` on `d76c2a8` completed `success`.


## 2027-01-02T01:41:15+05:30 — v0.2.4-desktop-xfce cloud build, signed release, and KVM smoke success
- Dispatched `build-core` run `53184183893` (success) and `build-profiles` desktop-xfce run `53184185969` (success) for version `0.2.4` on HEAD `47818c3`.
- Assembled ISO via `assemble-release` run `53189346076` (success); signed `SHA256SUMS` with project Ed25519 key, verified metadata locally, published release `v0.2.4-desktop-xfce` (ISO 6,122,303,488 B, SHA256 `21296a799f20698531bba3ffa647fcad0385554f0b52b69761bd5d32b769d747`, 4 chunks).
- Hosted KVM QEMU smoke run `53191042268` completed success: KVM host acceleration; all 11 direct checks true; UEFI alive with 7 nonblank screenshots; OCR detected Debian Live XFCE desktop/chooser and AI Pendrive markers. Log saved to `logs/run/qemu-smoke-53191042268.log` (gitignored).
- Updated `PROJECT_CONTEXT.md`, `ROADMAP.md`, `HANDBOOK.md` and HTML siblings.
