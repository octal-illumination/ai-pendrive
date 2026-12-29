# ai-pendrive — Researched Ideas

> **Note:** All documentation and code in this project are purely AI-generated.

## 2026-12-27T03:05:00+05:30 — Upstream references carried into SPECIFICATION §9
Status: [Complete]

1. **What was asked / The Problem:** Design a secure portable Debian live USB
   with signed boot, encrypted persistence, per-egress networking, and a full
   AI/dev/browser toolchain.
2. **Why the search was done:** Establish supported upstream implementation
   paths and conformance rules for live-build, Secure Boot/UKI, dm-verity, LUKS2,
   networking providers, Tor, browsers, Tailscale, and Android tooling.
3. **Summary of Findings:** Debian 13 live-build is the base; Secure Boot needs
   signed shim/GRUB/UKI and signed command-line options; dm-verity seals root;
   LUKS2 + Btrfs provides encrypted persistence; egress isolation uses netns +
   nftables; wireguard-based providers need namespace-scoped interfaces; Tor is
   universal through proxy-only egress; Tailscale service should stay disabled at
   boot; Android emulator needs KVM for practical speed.
4. **Final Decision & Rationale:** Adopted these rules in SPECIFICATION §3 and
   ARCHITECTURE; open validation items tracked in SPECIFICATION §2.4 / ROADMAP.

## 2026-12-27T18:42:07+05:30 — Public GitHub Actions + split builds + gdrive-crypt signing/credential backup
**Status:** [Complete]

1. **What was asked / The Problem:** Can ai-pendrive build via free public GitHub Actions, split work to avoid limits, distribute a bigger image, and back up signing keys/credentials to gdrive-crypt?
2. **Why the search was done:** User proposed public repo for unlimited standard minutes and gdrive-crypt for secret/large-artifact storage; feasibility and key-security boundaries needed confirmation.
3. **Summary of Findings:** Public standard runners: free/unlimited, 4 vCPU/16 GB/14 GB SSD, 6 h/job, 20 concurrent; private Free: $12/month compute + 500 MB artifacts. Releases: up to 1000 assets, <2 GiB each, no total/bandwidth cap. `gdrive-crypt:` accessible via rclone (no local mount present; no ai-pendrive folder yet). Monolithic full image is risky on 14 GB disk; use split component/profile jobs, runner cleanup, direct split Release uploads, local final assembly/signing. Private keys/credentials must never enter public repo or public CI.
4. **Final Decision & Rationale:** Yes with caveats. Plan split workflows + modular scripts, local signing/publish, public cert/minisign pubkey in repo, private keys in gitignored `secrets/`, age-encrypted archive in `gdrive-crypt:ai-pendrive/credentials/`, image chunks in `gdrive-crypt:ai-pendrive/images/`. Awaiting explicit consent and passphrase/public/gdrive confirmations.


## 2026-12-28T23:41:53+05:30 — Debian snapshot pinning for live-build and container build environment
Status: [Complete]

1. **What was asked / The Problem:** Pin the isolated Debian 13 build environment and live-build inputs to a reproducible Debian snapshot.
2. **Why the search was done:** Need correct live-build mirror/config options and valid snapshot repositories for trixie, updates, and security.
3. **Summary of Findings:** Debian snapshot `20261227T000000Z` serves trixie, trixie-updates, and trixie-security with signed Releases; live-build supports `--mirror-bootstrap`, `--mirror-chroot`, `--mirror-chroot-security` and copies `config/apt/apt.conf` into the build chroot; snapshot security Release files expire, so `Acquire::Check-Valid-Until "false"` is needed for pinned builds.
4. **Final Decision & Rationale:** Pin the container base digest and snapshot timestamp in `build-env/`, share `config/apt/apt.conf` between container and live-build, and route local/CI builds through one wrapper so both paths use identical inputs.

## 2026-12-29T02:43:13+05:30 — live-boot dm-verity sidecars and live-build Secure Boot
Status: [Complete]

1. **What was asked / The Problem:** Confirm the exact live-boot dm-verity artifacts and live-build Secure Boot requirements before wiring signing into ISO assembly.
2. **Why the search was done:** Avoid inventing incompatible filenames or options; live-boot and live-build source/manpages define the runtime contract.
3. **Summary of Findings:** live-boot looks for `filesystem.squashfs.verity`, reads root hash from `filesystem.squashfs.roothash` or `dm-verity-root-hash=`, and attaches `filesystem.squashfs.roothash.p7s` as `verity.roothashsig`; `dm-verity-enforce-roothash-signature` panics if no signature exists. live-build `--uefi-secure-boot enable` expects `shim-signed` and `grub-efi-amd64-signed` and installs needed packages into the chroot; signed builds require local MOK enrollment for the project cert.
4. **Final Decision & Rationale:** Implement sidecar names exactly as live-boot expects, keep root hash bare hex without newline, sign root hash/kernel/UKIs only when local signing material is present, and leave hosted builds unsigned without signature enforcement.

## 2026-12-29T06:32:30+05:30 — Official sources and trust roots for optional repositories (Qubes, Hyprland, Android SDK, mock, Catalyst, checkpatch)
Status: [Complete]

1. **What was asked / The Problem:** Integrate Qubes OS repository with its signing key, Hyprland desktop via official Debian repo, Google Android SDK cmdline-tools, Fedora mock, Gentoo catalyst, and kernel checkpatch into the image with GUI/TUI toggle and documented trust/risk, without relying on untrusted third-party repos.
2. **Why the search was done:** Need authoritative upstream URLs, signing-key fingerprints/signature validity, snapshot package availability, official checksums, container image digests, and container privilege requirements before writing integration code and risk disclosures.
3. **Summary of Findings:** Qubes OS `deb.qubes-os.org/r4.3/vm/dists/trixie/InRelease` has a good signature from the official Qubes OS 4.3 Debian Packages Signing Key (RSA 4096, fingerprint `1B496066C096FE93D4CF0A6E720415900AB8C804`); official key url returns 200; repo carries domU/template packages, not dom0. Debian snapshot `20261227T000000Z` `trixie-backports` is signed with `NotAutomatic: yes`/`ButAutomaticUpgrades: yes` and contains `hyprland 0.55.2+ds-1~bpo13+1`, `xdg-desktop-portal-hyprland`, `hyprpaper` (main has `waybar`, `foot`, `fuzzel`, `grim`, `slurp`, `xwayland`, `xdg-desktop-portal-gtk`). Google `repository2-3.xml` lists `commandlinetools-linux-17093898_latest.zip` (172,115,615 bytes) with SHA-1 `004febf4fc1c08a429c3a8bb9811ce5b48c69652`; download URL returns HTTP 200. Fedora mock docs recommend container use and require `--privileged` for mock in rootless Podman (Podman caps privileges at user level); Fedora 44 registry image digest `sha256:1b2d221135b763b7e77e6f0b0ff299eb57009791c1f92c944d55b840234eebd8`. Gentoo official `docker.io/gentoo/stage3` digest `sha256:b9fdc2fde5005e888c7a1a04bd788c5c92dc542625bd46429e82e83c0ab099e3` exists and Catalyst is official Gentoo Release Engineering tool. Kernel `checkpatch.pl`, `spelling.txt`, `const_structs.checkpatch` ship in kernel source and Debian `linux-source`, not as a separate Debian package. live-build `--backports true` emits `trixie-backports` entries from configured mirrors; a build hook must strip build-only snapshot backports entries so runtime uses `ai-repo`'s `deb.debian.org` source.
4. **Final Decision & Rationale:** Implemented `ai-repo` profiles with official sources/trust roots, default policy (official Debian backports + builtin checkpatch enabled/low risk; Qubes domU, Google SDK, Fedora mock, Gentoo catalyst disabled with risk confirmation), signed apt source/state handling, checksum-verified SDK install, official digest-pinned container images with required `--privileged`, build-time checkpatch extraction, `--backports true` for `desktop-hyprland`, GUI/TUI toggles, and offline tests. Qubes remains template/builder-VM-only with no dom0 packages/keys active by default.
