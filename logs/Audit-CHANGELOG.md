# ai-pendrive — Audit Change Log

> **Note:** All documentation and code in this project are purely AI-generated.

## 2026-12-27T03:05:00+05:30 — Documentation/scaffold audit baseline
- Verified architecture decisions match approved requirements: signed Secure Boot
  with non-SB fallback, IPv6/MAC deny/random defaults with signed overrides,
  provider limits not OS-enforced, Tor universal, Tailscale disabled at boot,
  universal storage with user-mounted extras, Pi/OpenCode only initially.
- No secrets, keys, certificates, or ISO artifacts created or committed.
- No build/sign/partition/USB/hardware action performed.
- Secrets policy recorded in SPECIFICATION.md Section 3.2 / Section 6.

## 2026-12-27T04:45:00+05:30 — Requirements expansion audit
- Recorded security-critical policies: Quad9 DoH/DoT default; ISP/DHCP DNS never automatic and only explicit manual selection; fail closed on resolver failure; Tor DNS via SOCKS/Tor DNSPort; VPN-over-Tor requires TCP-capable transport and fails closed otherwise.
- Recorded storage safety: all devices visible unmounted; click RW/right-click RO mount only on explicit user action; no auto-mount; VM disks on external media require prior user mount.
- Recorded honest limits: WireGuard UDP cannot traverse Tor; Hackintosh requires compatible hardware + Apple licensing; no OS images bundled; iPhone Bluetooth transfer limits documented.
- Verified no secrets/credentials/private URLs in catalog/chooser; no build/sign/partition/VM/USB/hardware action performed.
- Ledger reconciliation: recorded root/linux context + HTML regeneration in their domain/workspace logs.

## 2026-12-27T15:36:12+05:30 — Progress dashboard ETA audit
- Change is read-only dashboard logic in `scripts/backup/progress.py`; no credentials, remote writes, mounts, or process-control changes.
- Verified ETA calculations do not alter upload/verify scripts; live monitor output matches current resumable upload state.

## 2026-12-27T16:02:50+05:30 — Git credential and repository hygiene audit
- Verified `<github-token-file>` is used transiently (`GH_TOKEN` for GitHub API, temporary `GIT_ASKPASS` for push) and never embedded in remote URL, command arguments, repo files, or logs; helper is deleted after use.
- Added ignore rules for `tmp/`, secrets/keys (`.env*`, `*.token`, `*.secret`, private key files, `*.p12`, `*.pfx`), Python cache, and disk/VM images.
- Scanned all 78 candidate tracked files for token/private-key patterns (GitHub, AWS, OpenAI-style, private key blocks); no matches found. `tmp/`, `logs/backup-pipeline.log`, and runtime log dirs are ignored.
- Verified private repository `<owner>/ai-pendrive` created; no secrets or private keys committed; no build/signing/mount/process-control action performed.

## 2026-12-27T20:18:19+05:30 — Backup progress recovery + verification audit
- No external storage mount/remount, credential printing, or secret writes; rclone continues using existing user config; verify-gdrive refuses root execution.
- `flock` prevents duplicate gdrive verification; resumed chunks rely on prior verified log entries, while remaining chunks and full decompressed raw stream are verified with sha256/size checks.
- Auto-start only launches when copy/upload completion markers exist and no verification is running/complete/failed.

## 2026-12-27T20:58:26+05:30
- Dashboard-only change in `scripts/backup/progress.py`: separated chunk and overall progress/ETA reporting; no backup/verification logic altered.

## 2026-12-27T21:36:01+05:30 — Release pipeline and repository hygiene audit
- Added workflows and scripts that keep all private signing material out of hosted CI; only public certs/pubkey in `config/signing/` are tracked and `secrets/` is gitignored.
- Verified `scripts/keys/audit-secrets.sh` (`--tracked`) passes after boundary fix and doc/log scrub; public visibility still requires one-time history rewrite/push.
- Checked all new shell scripts with `bash -n` and `shellcheck -S warning -x` (clean); YAML workflows parse and pass yamllint; Python helpers compile; split/sign/verify/join/fetch self-test passed. No secrets printed or embedded.

## 2026-12-27T21:45:10+05:30 — Public-release history hygiene audit
- Force-pushing the orphan commit did **not** immediately make the old private commit `e49d5ee` inaccessible on GitHub (commit-by-SHA API still returned 200 while the repo was public).
- Mitigation: set repository private immediately, deleted it, recreated it fresh public, and pushed only the clean orphan `main` (`9f690c2`). Verified old SHA now returns `422 No commit found`; `scripts/keys/audit-secrets.sh --history` passes locally; CI on `9f690c2` passed.
- Noted PAT permissions: contents push works, Actions workflow dispatch returns 403; tag pushes are used to trigger builds.

## 2026-12-27T23:04:24+05:30 — Release signing and publication audit
- Signed only release metadata (`SHA256SUMS`) locally with the project Ed25519 release key from gitignored `secrets/signing/`; private key and passphrase were never printed, committed, or sent to hosted CI.
- Uploaded `SHA256SUMS.sig` (64 B) to release `v0.1.0-core` and published the release only after locally verifying manifest/chunk SHA256 checksums and signature with tracked public key `config/signing/release-signing.pub`.
- Confirmed published release assets: manifest.json, SHA256SUMS, SHA256SUMS.sig, and one 963,864,576-byte ISO chunk; no private material in repo or logs.

## 2026-12-28T00:08:52+05:30 — Release asset delivery and upload selection audit
- Confirmed direct release mode preserves signed manifest and `SHA256SUMS` verification; private keys remain local and hosted workflows still receive no signing secrets.
- Verified upload/mirror asset selection derives from signed manifest chunk names (validated against safe filename regex), not wildcard globbing; direct and chunked modes use the same verification path.
- Ran `scripts/keys/audit-secrets.sh --tracked` (pass), docs HTML `--check` (pass), and direct/chunked fetch tests with ephemeral test keys only.


## 2026-12-28T00:29:12+05:30 — Direct full-ISO release republish audit
- Recreated `v0.1.0-core` from clean release state (old release and remote tags deleted first), removing the obsolete `.part.000` asset and stale signature before upload.
- Downloaded the full direct ISO (963,864,576 B) to persistent local storage; confirmed `sha256sum -c SHA256SUMS` for manifest and ISO, and ISO 9660 bootable volume ID `AI_PEND_0_1_0`.
- Signed only `SHA256SUMS` locally with the gitignored Ed25519 key, uploaded `SHA256SUMS.sig` to the draft, published `v0.1.0-core`, and verified the signature with tracked public key via `--meta-only`. No private keys or tokens were logged or committed.

## 2026-12-28T03:36:00+05:30 — Hosted QEMU smoke workflow audit
- Reviewed `.github/workflows/qemu-smoke.yml`: manual dispatch only, `permissions: contents: read`, no signing secrets or write/release steps, downloads the verified public release through `fetch-image.sh --stream`, and uploads only test artifacts (7-day retention).
- KVM handling is limited to an ephemeral Actions runner `/dev/kvm`; TCG fallback is automatic. No host or local QEMU process was started; no physical or external storage was mounted or written.
- Regenerated documentation HTML siblings with the sanctioned generator; `generate-docs-html.sh --check .` passed and no secrets/personal paths were added.

## 2026-12-28T03:39:30+05:30 — QEMU workflow commit audit
- Committed 15 files in `c8c8ed6`: workflow, three testbed scripts, docs/HTML, and logs. No private keys, credentials, or hosted signing secrets are included; workflow remains manual dispatch and read-only.
- Pushed only to `origin/main` (`9681236..c8c8ed6`); no QEMU or workflow execution occurred.

## 2026-12-28T03:57:18+05:30 — CI personal-path audit remediation
- Removed absolute `/home/<user>/Projects/` command paths from `logs/commands-log.md`; `audit-secrets.sh --tracked` passes.
- History audit failure traced to commits `c8c8ed6` and `7f283ad`; rewrite and force-with-lease push planned to eliminate flagged historical content.

## 2026-12-28T04:02:51+05:30 — CI audit verification
- Verified tracked and historical secret/personal-path audits pass locally after history rewrite (`b98f009`).
- GitHub Actions CI run 12 (`b98f009`) succeeded; workflow `validate` job passed both audit invocations.

## 2026-12-28T04:59:24+05:30 — GitHub token and dispatch audit
- Confirmed `~/.keys/github` is a valid fine-grained PAT for `octal-illumination`; `workflow_dispatch` endpoint accepted permission requirement `actions=write` but token lacks it (HTTP 403).
- Confirmed `repository_dispatch` endpoint succeeds (HTTP 204) with existing token; no token values were printed or written to tracked files.

## 2026-12-28T05:23:50+05:30 — QEMU smoke failure audit
- Run 52188555024: `direct` passed all checks; `uefi` returned `alive_before_quit=True` with `screenshots=[]`; `uefi-*.ppm` files were captured but never converted due to a file-existence race.
- Screenshot 420s showed the Debian boot menu, not the live system, so the test needed to send Enter and the OCR markers needed tightening to prevent a false-positive pass from menu text.
- No credentials were exposed in logs or artifacts; artifacts contain only QEMU/smoke output.

## 2026-12-28T05:37:33+05:30 — Hosted QEMU smoke success audit
- Run 52191057618 passed on hosted `ubuntu-24.04` with KVM; workflow permissions remain read-only (`contents: read`), no signing secrets used, and artifacts contain only QEMU/OCR smoke output.
- Verified UEFI screenshots show the Debian live system login on tty1 rather than the boot menu; OCR guard now rejects menu-only text.


## 2026-12-28T23:41:53+05:30 — Pinned build environment audit
- Build env base image digest pinned; Debian snapshot timestamp pinned to a verified snapshot date; apt sources use snapshot main/updates/security with Debian archive keyring verification.
- No signing keys or passphrases are copied into the build container; CI remains keyless and local signing stays outside hosted workflows.
- Snapshot Release expiry checks disabled only for pinned snapshot apt inputs; build commands still run in an isolated privileged Debian 13 container, not on the host.
- No container build, image build, USB write, mount, or partition action performed in this step.

## 2026-12-29T02:41:43+05:30 — Phase 1 integrity/signing/persistence security audit
- dm-verity output follows live-boot sidecar names (`filesystem.squashfs.verity`, bare-hex `.roothash`, optional `.roothash.p7s`); signed local builds enforce root-hash signature via GRUB kernel flag, while hosted unsigned builds omit signatures and enforcement.
- Private MOK key/passphrase paths remain gitignored under `secrets/`; only public MOK cert/der and enrollment text are included in the ISO/repo. Hosted release workflows never receive private keys.
- `make-persistence.sh` requires root + explicit `--yes-destroy-target`, refuses <256 MiB, ambiguous/unpartitioned/mounted block devices, never auto-guesses devices, and does not mount external storage automatically; formatting is below 256 MiB guard but destructive action was not executed during this change.
- Offline tests use stub commands/temp paths and dummy key material; no real private key material or personal paths added; `audit-secrets.sh --tracked` and `--history` passed.
- Residual risk: signed Secure Boot chain has not been built/booted end-to-end; UKI creation and MOK enrollment are not yet hardware/QEMU validated.

## 2026-12-29T05:00:41+05:30 — Runtime, boot-menu, and virtualization layer security audit
- Runtime helpers keep secrets out of ISO/logs: `ai-vault` encrypts credentials with OpenSSL AES-256/PBKDF2 and materializes only under session runtime dir; `ai-persistence` requires root + explicit `--device` + `--yes-destroy` and refuses mounted/ambiguous devices; `ai-mount` only lists/mounts/unmounts explicitly requested devices and never auto-mounts; `ai-run`/`ai-net` airgap uses `unshare -n` (full nftables/provider hardening still pending).
- Boot defaults deny IPv6 and randomize MAC via static sysctl/NetworkManager config; injected GRUB menu entries and `ai-boot-setup` provide five modes + IPv6/MAC overrides, but menu/overrides are not yet signed/enforced end-to-end (residual Phase 1 risk).
- `ai-vm` launches user-supplied ISOs only from readable paths into user-owned/already-mounted storage; libvirt daemons disabled at boot and started only on explicit `ai-vm start`; Android emulator requires post-boot Google SDK download.
- Live-build hook sets fish/user groups, enforces sudoers mode 0440, and disables optional libvirt daemons; no private keys or credentials added to repo/ISO/hosted CI. Offline tests use temp dirs/stubs and dummy ISO/data; no real storage/partition/USB actions performed.
- Shared package layers validated against pinned Debian snapshot indices; no unavailable vendor packages (Qubes/Android Emulator/NDK/Hyprland/mock/catalyst) are claimed as installed. Local secret/path audits (`--tracked` and `--history`) passed.

## 2026-12-29T06:32:30+05:30 — Optional repository/key/container security audit
- Qubes OS: bundled key `usr/share/keyrings/ai-qubes-os.gpg` is the dearmored official Qubes OS 4.3 Debian Packages Signing Key (RSA 4096, fingerprint `1B496066C096FE93D4CF0A6E720415900AB8C804`); `gpgv` verified `deb.qubes-os.org/r4.3/vm/dists/trixie/InRelease` with "Good signature". Repo profile is disabled by default, high risk, domU/template/builder-only, no dom0 packages, and enabling requires explicit confirmation; adding an apt key grants root-level repo trust and is documented.
- Android SDK: official Google cmdline-tools URL checked HTTP 200 and checksum matched Google `repository2-3.xml` (SHA-1 `004febf4fc1c08a429c3a8bb9811ce5b48c69652`); SHA-1 collision weakness documented; profile disabled by default, high risk, no automatic download/license acceptance; `sdkmanager --licenses` remains an explicit user action.
- Debian backports: default source uses official Debian archive keyring and `deb.debian.org`; pinned snapshot `trixie-backports` Release/InRelease verified (`NotAutomatic: yes`, `ButAutomaticUpgrades: yes`, hyprland 0.55.2+ds-1~bpo13+1); build-only snapshot backports entries are stripped by the live hook; low risk, no third-party key.
- Containers: Fedora image pinned by digest `sha256:1b2d221135b763b7e77e6f0b0ff299eb57009791c1f92c944d55b840234eebd8`; Gentoo stage3 pinned by digest `sha256:b9fdc2fde5005e888c7a1a04bd788c5c92dc542625bd46429e82e83c0ab099e3`; both disabled by default and build images only on explicit first wrapper use. Fedora mock docs require `--privileged` even for rootless Podman (capabilities capped at invoking user); both containers share host kernel and untrusted RPM/ebuild builds require VM isolation, documented in profile risk text/docs.
- Kernel checkpatch comes only from official Debian `linux-source` tarball extraction, no third-party script/repo; wrapper runs `--no-tree` and fails closed if disabled/missing.
- Tests run under temp `AI_REPO_ROOT` with stub tools; no real apt source writes, key imports, network downloads, container pulls/builds, or signing material touched. Secret/path audits (`--tracked`, `--history`) passed.
- Residual risk: latest ISO with `ai-repo`/Hyprland/optional profiles has not been built or booted; actual Qubes repo enablement only validated at signature/key/source level; Google SDK/container images not downloaded/built in this step.

## 2026-12-29T08:07:26+05:30 — Kernel/firmware/repository prerequisite audit (research Q&A)
- Audited Debian 6.12.117 amd64 kernel config: dm-crypt/integrity/verity, squashfs/overlay/btrfs, namespaces/cgroups/seccomp, KVM/VFIO/IOMMU, virtio/vhost/vsock, Xen frontends, DRM/wireless/Bluetooth modules are present; live-boot initramfs hook adds dm-verity/loop/squashfs/overlay/sd_mod/net modules.
- Found profile gaps to address later: full hardware firmware and ntfs/exfat/wireguard/cryptsetup-initramfs packages only in desktop-xfce; checkpatch enabled by default on core/browser/ai without perl/linux-source; mock/catalyst wrappers require podman absent on core; google-android requires Java only in android-dev profiles; Waydroid/binderfs not covered.
- Install-to-USB research only: current ISO has no installer (`--debian-installer none`); live-installer udeb via live-build and Calamares packages exist; installing to USB needs second target medium, bootloader/Secure Boot/LUKS/initramfs/USB module handling; no destructive or installer action performed.
- Cloud build/KVM smoke remains unrun for new commits; CI-only validation passed; no local build, token action, tag, or release created. Token still lacks workflow_dispatch actions permission; repository_dispatch works for qemu-smoke only.

## 2026-12-29T09:31:26+05:30 — Security audit for kernel verification, selection hooks, installed USB, and bounded logs
- Kernel config verification reads `/boot/config-*` and 130 required options; manifest validated against Debian 6.12.117 amd64 config. Does not change signing chain; keeps Debian signed kernel and deferred Secure Boot caveats.
- Software selection resolver accepts only option ids from catalog, validates package-name regex, recomputes packages/repos (ignores untrusted JSON `packages`/`repositories` fields); build hook 0150 enables selected repos from generated list. Selecting `google-android` downloads official cmdline-tools with fixed SHA-1 at build time (build network required; proprietary license acceptance remains runtime); `repo-qubes-domu` only writes signed apt source/state with bundled verified key; mock/Catalyst only state/profile (no image build during ISO build).
- Repo wrappers fail fast on missing prerequisites (Podman, Java, checkpatch/perl) rather than silently enabling broken profiles; kernel-checkpatch default disabled and requires extracted script + linux-source/perl.
- Installed-USB mode uses Debian live-installer (`--debian-installer live`) and manual target selection; cannot target currently mounted live USB by design; install is destructive and requires explicit user action/consent. `ai-storage prune` only deletes journal data via journalctl vacuum and files under `/var/log/ai` older than configured days (default 7); never touches user data/mounted storage.
- Bounded journald (`256M`/`64M`, 7d), logrotate (`25M`, 3 rotations), tmpfiles cache cleanup; all shipped in image and inherited by installed system.
- Offline tests use temp dirs/stubs; no real installer, target disk, network download, cloud build, or KVM run executed in this step. Secret/path audits passed. Residual: full ISO with new layers not yet built/booted; mock/Catalyst container runtime and installed-USB apt/boot behavior need cloud+KVM validation.

## 2026-12-29T09:55:00+05:30 — Build environment bootstrap transport note
- First cloud build attempt failed before building image (CA cert absent in slim base image); bootstrap sources now use HTTP snapshot metadata verified by signed Release/InRelease + Debian archive keyring + package hashes; ca-certificates installed in container before live-build HTTPS mirrors. No secret/key exposure; no build artifact released from failed runs.

## 2026-12-29T10:10:00+05:30 — Kernel manifest correction from real build
- Actual Debian 6.12.117 cloud build kernel config lacks `CONFIG_NTFS_FS`; manifest trimmed to 129 options actually present; NTFS access is via `ntfs-3g` FUSE in hardware layer. No security regression; kernel hook correctly failed closed and prevented an unverified image build.

## 2026-12-29T10:25:00+05:30 — Build robustness fix for live-installer layout
- No security change: build-rootfs now locates the generated squashfs deterministically under work dir (with fallback search) and uses its parent binary dir for boot tar; build-env includes `file` utility for installer script.

## 2026-12-29T11:15:00+05:30 — Build workdir isolation fix
- Restored `cd "$WORK_DIR"` so live-build writes `chroot/`/`binary/`/ISO inside the isolated work tree instead of repo root in build container; regression test added. No security/credential change.

## 2026-12-29T20:42:56+05:30 — Boot setup hardening and QEMU verification fix
- Build hook now fails closed if baseline units (`ai-boot-setup`, `NetworkManager`, `systemd-resolved`) are missing instead of silently skipping all enables; optional lightdm only enabled when installed. Added `systemd-resolved` to core baseline package list. Optional libvirt daemons/sockets disabled when present (user action required to start).
- QEMU direct smoke now correctly parses double-underscore marker blocks; airgap/persistence evaluation matches actual guest output. UEFI OCR check still validates rendered boot/desktop text, no security claim beyond prior heuristic. No secrets or credentials touched.


## 2026-12-29T20:52:28+05:30 — Fix commit verified in CI
- `9f6efe5` includes hook fail-closed baseline unit checks, `systemd-resolved` in core packages, QEMU marker regex fix, UEFI OCR desktop markers, and regression test `testbed/test-qemu-checks.py`. GitHub Actions CI run `52549961591` passed shell/python syntax, docs audit, secret/path audit, and offline tests. No secrets or credentials changed.


## 2026-12-29T22:00:23+05:30 — Release publication, KVM smoke pass, and secret-scan incident
- Published signed release `v0.2.1-desktop-xfce` (Ed25519 metadata signature verified locally); no signing secret was committed or printed.
- KVM QEMU smoke run `52561186261` passed direct + UEFI checks on `eab1b00`; no local device/USB/kernel/boot-chain changes.
- Incident: GitHub push protection blocked commit `d773bac` because an unquoted heredoc expanded a PAT into `logs/commands-log.md`; token was redacted locally, commit amended to `eab1b00`, push succeeded, secret scan clean. PAT was never pushed to remote; consider rotating it as defensive hygiene.


## 2026-12-29T23:09:25+05:30 — Boot assurance reporting and destructive write safety
- Boot helpers now report Secure Boot state from `SecureBoot-*` EFI variables and signed dm-verity cmdline intent; full vs reduced assurance is visible in `ai-tray --status`/`ai-stick status` with a warning on reduced assurance. This is informational status, not firmware/hardware attestation.
- Rescue mode masks network and display services at runtime; Wipe mode only records a marker and requires explicit `ai-persistence wipe --yes-destroy`, preventing automatic erasure.
- `write-usb.sh` validates release hash before touching a block device, rejects partitions, mounted disks, undersized targets, and non-/dev paths, and requires typed confirmation unless the explicit destructive flag is provided. No real device writes or partition operations were performed.
- Persistence helper now loads boot state before unlock (fixing Snapshot read-only enforcement) and resolves `/dev/disk/by-label/AI_PERSISTENCE` symlinks. Secret/path audits remain clean.


## 2026-12-30T01:21:02+05:30 — v0.2.2 release published and smoke-validated
- `v0.2.2-desktop-xfce` release assets are signed and public; signature metadata verified locally with `verify-release.sh --meta-only`.
- KVM QEMU smoke `52598368171` passed on commit `8222032`: direct checks include airgap network namespace isolation, LUKS2 authenticated integrity + Btrfs format/unlock/lock, default IPv6 denial, Quad9 DNS, and ephemeral boot state; UEFI boot produced nonblank desktop screenshots. No signing secrets or credentials were committed; secret/path audits remain clean.
- Direct smoke harness now transfers a base64 script file to avoid serial tty-flush loss of commands; no product security checks weakened. Failed runs `52588637979`/`52594295655` were harness flakiness and are documented.

## 2026-12-30T13:55:38+05:30 — Signed boot override tokens enforced fail-closed
- Boot-menu IPv6/MAC overrides now carry RSA/SHA-256 signatures (`ai.sig.*`) generated only in signed local builds; `ai-boot-setup` verifies them against the embedded project boot certificate and rejects unsigned or mismatched overrides with warnings instead of accepting kernel-command-line changes. Unsigned builds omit signatures so overrides stay disabled by default. Public certificate embedded under `/etc/ai-pendrive/boot-signing-cert.pem`; private key remains gitignored local only. Signed GRUB/UKI chain itself and MOK enrollment end-to-end remain pending.

## 2026-12-30T15:25:59+05:30 — Phase 1 signed UKI/verity/persistence security review
- Security design: signed builds sign only per-profile UKIs with project MOK key and leave `/live/vmlinuz` unsigned, so Secure Boot must use the UKI chain and cannot be bypassed by editing `grub.cfg`; signed UKI cmdlines embed verity root hash, enforce PKCS#7 root-hash signature, and sign IPv6/MAC override tokens. Debian kernel required-config manifest now checks `DM_VERITY_VERIFY_ROOTHASH_SIG_SECONDARY_KEYRING`, `SECONDARY_TRUSTED_KEYRING`, and `INTEGRITY_PLATFORM_KEYRING`.
- Destructive target safety: `partition-usb.sh` requires root + explicit `--yes-destroy-target`, rejects non-block/non-whole-disk/mounted targets and existing partition 2, and only appends GPT partition 2 type 8309; `write-usb.sh` now supports interactive typed confirmation (requires `--yes-destroy-device` when non-interactive), validates persistence size/free space, and checks ISO hash before device writes. No real device/partition writes performed.
- Release verification now checks signed manifest size and hash for ISO; private keys remain gitignored; no secrets committed. Audit/secrets checks to be re-run before commit.


## 2026-12-30T15:56:13+05:30 — Phase 1 CI security-gate verification
- GitHub Actions run `52727202572` passed on commit `d6f1e66`, including CI syntax/validation/secret audit and offline security test suites for signed UKI assembly, dm-verity root-hash enforcement, boot override fail-closed verification, persistence partitioning safety, and USB write confirmation/target checks.
- No private signing keys or credentials were committed; local private material remains gitignored. Hosted builds remain unsigned baseline; physical Secure Boot/MOK and real USB writes were not performed.


## 2026-12-30T17:31:28+05:30 — v0.2.3 hosted build/smoke security verification
- Hosted KVM QEMU smoke `52742146236` passed on commit `3fd4858`: direct security checks all true (IPv6 denied by default, Quad9 DNS default, airgap namespace isolation, ephemeral boot state, LUKS2 authenticated integrity + Btrfs persistence, core tools/profile packages, lightdm enabled).
- Release `v0.2.3-desktop-xfce` metadata `SHA256SUMS` was signed with the project Ed25519 key and verified locally; streaming fetch validated signed metadata and full ISO hash/size before smoke. Release is published public; private keys remain local/gitignored.
- Hosted ISO is unsigned Secure Boot baseline (no private signing keys in CI) and reports reduced assurance; physical Secure Boot/MOK enrollment and real USB device writes were not performed.

## 2027-01-01T20:41:50+05:30 — Offline security verification of runtime helpers
- Verified fail-closed vault auto-lock/session material cleanup, explicit storage mount/backup and no-auto-mount policy, signed boot override enforcement, DNS/egress policy checks (IPv6/airgap/ISP explicit) and VM user-media/negative validation through the offline CI suites; no secrets or personal paths found by repository audits.

## 2027-01-01T23:48:06+05:30 — CI verification for runtime helpers
- Verified GitHub Actions CI run `53156961195` passed for commit `bcd3fb9`, covering syntax, secret/history audits, and all offline test suites.

## 2027-01-02T01:41:15+05:30 — v0.2.4 release and smoke verification
- Release metadata signature verified locally (`verify-release.sh --meta-only`, RC=0); hosted KVM smoke passed all direct checks including IPv6 default deny, Quad9 DNS, airgap isolation, ephemeral state, and LUKS2/Btrfs persistence.
