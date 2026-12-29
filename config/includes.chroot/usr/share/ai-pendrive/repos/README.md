> **Note:** All documentation and code in this project are purely AI-generated.

# Optional Software Repositories

`ai-repo` manages optional package/tool repositories integrated in the image by
default. Each profile documents what it is, why it was chosen, its trust root,
and its risks. Toggle with `ai-repo enable|disable <id>` (CLI) or
`ai-control` -> Software repositories (GUI/TUI). Apt repositories only add a
signed source; they never uninstall packages on disable and never install
packages by themselves. High-risk profiles require confirmation (`--yes` for
non-interactive/GUI after explicit prompt).

| ID | Kind | Default | Source / trust | Why included | Main risk |
|---|---|---|---|---|---|
| `debian-backports` | apt | enabled | Official Debian trixie-backports, Debian archive keyring | Hyprland 0.55.2 and matching libhypr* are packaged there | Backports can pull newer kernels/libs; NotAutomatic keeps normal upgrades stable; review `-t trixie-backports` installs |
| `qubes-os` | apt | disabled | Official Qubes OS r4.3 Debian trixie domU repo; bundled official `Qubes OS 4.3 Debian Packages Signing Key` fingerprint `1B49 6066 C096 FE93 D4CF 0A6E 7204 1590 0AB8 C804`; InRelease verified | Debian has no Qubes packages; Qubes packages domU agents for templates/HVM builder VMs | Not dom0/builder packages and not for a normal live image; adds qrexec/Qubes services and privileges; enable only in a Qubes template/builder VM; adding apt key trusts repo as root |
| `google-android` | sdk | disabled | Official Google `dl.google.com/android/repository` cmdline-tools 17093898, SHA-1 `004feb...9652` from Google's XML | Debian android-sdk lacks Emulator/NDK/modern platforms; sdkmanager installs them | Proprietary SDK license (explicit `sdkmanager --licenses`), multi-GB downloads, SHA-1 collision weakness, telemetry/non-free components, KVM needed for emulator |
| `fedora-mock` | container | disabled | Official `registry.fedoraproject.org/fedora@sha256:1b2d221135b763b7e77e6f0b0ff299eb57009791c1f92c944d55b840234eebd8` (Fedora 44) + Fedora mock 6.9 packages; Containerfile builds local image on first use | mock is the official Fedora/RHEL RPM builder; not packaged in Debian trixie | First run downloads/builds image; mock runs with `--privileged` in rootless Podman (user-namespaced; Fedora docs require it for nspawn/dnf installroot) with workspace bind-mounted; not safe for untrusted SRPMs; no VM isolation |
| `gentoo-catalyst` | container | disabled | Official `docker.io/gentoo/stage3` digest `sha256:b9fdc2...099e3` + official Gentoo Portage `dev-util/catalyst` | Catalyst is Gentoo RelEng's official stage/live builder; no Debian package | First run syncs Portage and emerges catalyst (large/slow); root-like chroot builds in container with bound workspace; untrusted trees need VM isolation |
| `kernel-checkpatch` | builtin | disabled (enable after selecting linux-source/perl) | Official Debian `linux-source-6.12` / kernel.org `checkpatch.pl` | `checkpatch.pl`, `spelling.txt`, `const_structs.checkpatch` extracted at build time to `/usr/local/share/ai-pendrive/checkpatch`; `ai-checkpatch` runs it with `--no-tree` and passes through arguments; enabling fails fast if the script/perl is missing | Style checker has false positives/negatives; no third-party repo/key introduced |

## Notes

- Key/checksum provenance is recorded in each `.conf` file and shown by
  `ai-repo show <id>`; `ai-repo list` shows effective state.
- `debian-backports` is the only repo enabled by default. It is an official
  Debian archive and Debian sets `NotAutomatic: yes`; no third-party trust is
  enabled by default.
- Qubes dom0 and Qubes-builder-v2 are not shipped as apt repos. Qubes builder is
  source tooling (`https://github.com/QubesOS/qubes-builder`); use a dedicated
  Qubes builder VM/container and never install dom0 packages in the live image.
- Mock and Catalyst container images are built locally on first use (on the
  booted pendrive's resources), never during image build.
- Android emulator/NDK/platforms are installed explicitly after enabling with
  `sdkmanager`; the image only preinstalls Debian SDK/build-tool packages.
