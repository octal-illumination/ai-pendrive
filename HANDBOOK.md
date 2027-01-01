<!-- HTML sibling: regenerate ONLY via the workspace docs generator script — Rule 18c left-aligned CSS. Never hand-roll pandoc. -->
# Portable AI Workstation USB — Handbook

> **Note:** All documentation and code in this project are purely AI-generated.

## Status

This handbook describes the current and planned user/developer interface. The
architecture, specification, roadmap, scaffold, chooser assets, backup tooling,
signing-key tooling, pinned Debian 13 build environment, `live-build` image
configuration, Phase 1 integrity/signing/UKI/partitioning helpers, chunked
GitHub-release pipeline, runtime `ai-*` helper sources, and non-core
virtualization/build/Android package layers exist. Phase 1 implementation is
complete: assembly builds per-profile UKIs for the shim/GRUB/UEFI chain, signed
local builds produce MOK-signed UKIs with embedded dm-verity root hashes and
enforced root-hash signatures, `write-usb.sh` can append and format the LUKS2
Btrfs persistence partition, and boot-mode/override behavior is covered by
offline and assembly tests. `v0.2.4-desktop-xfce` is the latest
cloud-smoke-validated release and validates the Phase 1 UKI/verity/persistence
pipeline in a fresh hosted ISO (unsigned reduced-assurance baseline). Complete
GUI/tray parity, later roadmap phases, and physical USB/firmware validation
remain pending. Commands marked **(planned)** describe the full target
interface; the implemented helper subset is listed below.

## Build and Write the Image (Developer)

### Prerequisites

- Debian 13 (trixie) build host inside an isolated VM/container (never build
  directly on the daily host). The container definition lives in `build-env/`:
  `Containerfile` pins the Debian 13 base digest and build tooling, while
  `SNAPSHOT` pins the Debian snapshot timestamp used by both the container and
  live-build mirrors. Enter it with `scripts/build/run-in-build-env.sh`.
- Root/sudo only inside the isolated build environment.
- Project signing keys and enrollment certificate available only in that
  environment; never committed to the repository.
- A USB pendrive whose entire contents may be destroyed; confirm the exact block
  device before writing.

### Build and verify workflow

```bash
cd the project root
# Build inside the pinned Debian 13 container:
bash scripts/build/run-in-build-env.sh \
  bash scripts/build-image.sh --profile core --version 0.1.0
# Verify release metadata and a downloaded/reassembled ISO:
bash scripts/verify-release.sh --dir <release-dir> --iso <iso-file>
```

To refresh inputs, review and update `build-env/SNAPSHOT` and the pinned base
image digest in `build-env/Containerfile` in the same change. Hosted workflows
invoke the same wrapper, so local and CI builds use identical snapshot
sources.

Current pipeline release artifacts are published directly when the ISO fits
under the per-asset limit (default 1900 MiB, safely below GitHub's 2 GiB asset
cap), or chunked (`<1.9 GiB` each) when larger:

- direct mode: `ai-pendrive-<version>-<profile>-amd64.iso`
- chunked mode: `ai-pendrive-<version>-<profile>-amd64.iso.part.000...`
- `manifest.json` (delivery mode + asset/chunk names and hashes), `SHA256SUMS`,
  `SHA256SUMS.sig`
- planned SBOM and build manifest additions

### Phase 1 integrity and signing helpers

`scripts/build/assemble-iso.sh` verifies the staged shim/GRUB chain, runs
`make-verity.sh` on the profile `filesystem.squashfs` (producing `.verity`,
bare-hex `.roothash`, and, when local signing material exists, `.roothash.p7s`),
and builds eight per-profile UKIs (`EFI/Linux/ai-pendrive-*.efi`) for Ephemeral,
Persistent, Snapshot, Rescue, Wipe, IPv6, Stable MAC, and Permanent MAC using
`make-uki.sh` (`ukify` + `systemd-boot-efi`). UKI command lines embed
`dm-verity-root-hash=filesystem.squashfs:<hash>`; signed local builds also add
`dm-verity-enforce-roothash-signature` and RSA/SHA-256 override tokens. If
`config/signing/boot-signing-cert.pem`, `secrets/signing/boot-signing.key`, and
optional `secrets/credentials/mok.pass` are present, assembly signs only the
UKIs with `sign-boot.sh` (leaving `/live/vmlinuz` unsigned so Secure Boot must
use a UKI), copies public MOK media to `/live/mok/`, and embeds the DER
certificate plus enrollment text under `/etc/ai-pendrive/` in the rootfs.
Hosted CI has no private key, so its assembled ISO includes unsigned UKIs,
verity root-hash command lines, and public MOK media, but no signatures or
root-hash enforcement.

Standalone helper usage (explicit paths and confirmations only):

```bash
# Rootfs verity (signature optional):
bash scripts/build/make-verity.sh <rootfs.squashfs> \
  --sign config/signing/boot-signing-cert.pem secrets/signing/boot-signing.key \
  --passphrase-file secrets/credentials/mok.pass
# PE/COFF boot signing + manifest:
bash scripts/build/sign-boot.sh --cert config/signing/boot-signing-cert.pem \
  --key secrets/signing/boot-signing.key \
  --passphrase-file secrets/credentials/mok.pass --out-dir out/signed vmlinuz
# Explicit LUKS2 authenticated-integrity + Btrfs persistence target:
sudo bash scripts/build/make-persistence.sh --target /dev/sdXN --yes-destroy-target
# Or a preallocated image file:
sudo bash scripts/build/make-persistence.sh --target out/persist.img \
  --size 8G --yes-destroy-target
# Add GPT partition 2 to a written ISO disk and format it as persistence:
sudo bash scripts/build/partition-usb.sh --target /dev/sdX \
  --size rest --yes-destroy-target
```

`make-persistence.sh` refuses missing destructive confirmation, targets under
256 MiB, ambiguous block devices, mounted targets, and non-root runs;
`partition-usb.sh` requires explicit confirmation, a whole unmounted disk/loop,
an existing GPT ISO partition 1, and no existing partition 2 before appending
type `8309` and formatting LUKS2 integrity + Btrfs. Neither script auto-guesses
a device or auto-mounts external storage. Offline stub tests run via
`bash testbed/test-phase1-helpers.sh`, `bash testbed/test-assemble-iso.sh`,
and `bash testbed/test-runtime-helpers.sh` (vault, DNS, chooser, run, mount,
wallpaper, boot setup, and VM helper).

### Building and releasing with limited local disk

The release pipeline separates building, assembly, signing, and distribution:

- **Cloud assembly (recommended, no local storage):** trigger
  `build-core.yml`, `build-profiles.yml`, then `assemble-release.yml`. Hosted
  runners build unsigned components and assemble/publish the ISO (direct when
  <=1900 MiB, otherwise split into chunks) into a draft GitHub Release. `scripts/ci/sign-published-release.sh <tag>` signs only the
  metadata locally; add `--publish` after verification. Hosted runners have
  about 14 GB usable disk and a 6-hour job limit, so a very large final ISO may
  still need local or self-hosted assembly.
- **Assembly backed by an external volume:** mount the volume yourself (never
  automatic), place component bundles on it, and point all heavy paths at it:
  ```bash
  P="/media/<user>/<volume>/ai-pendrive"
  bash scripts/build-image.sh --version 0.1.0 --profile core --assemble-only \
    --components-dir "$P/components" --work-dir "$P/work" --out-dir "$P/out" --sign
  ```
  This keeps staging and release assets off the host disk; the host scripts still need
  the component bundles downloaded/extracted under `$P/components`.
- **gdrive-crypt is already encrypted:** uploads/backups go directly to
  `gdrive-crypt:ai-pendrive/` without extra encryption. gdrive has no compute,
  so assembly is not performed there; it stores credentials, manifests, and
  signed release assets (direct ISO or chunks).
  ```bash
  bash scripts/ci/sync-gdrive-release.sh 0.1.0 core <signed-release-dir>
  bash scripts/fetch-image.sh --stream-rclone \
    gdrive-crypt:ai-pendrive/images/0.1.0/core \
    --dest-dir /media/<user>/<volume>/ai-pendrive
  ```
- **Streaming verified download from GitHub:** downloads the direct ISO or each
  chunk directly into the final ISO on the destination volume, verifying every
  asset/chunk and the full image against the signed manifest without staging
  full artifacts locally:
  ```bash
  bash scripts/fetch-image.sh --repo OWNER/REPO --tag v0.1.0-core --stream \
    --dest-dir /media/<user>/<volume>/ai-pendrive
  ```
- **Signing keys:** `scripts/keys/generate-keys.sh` creates the local MOK boot
  key and Ed25519 release key; public material lands in `config/signing/` and
  private material in gitignored `secrets/`. Back up with
  `scripts/keys/backup-credentials.sh` to `gdrive-crypt:ai-pendrive/credentials/`;
  restore with `scripts/keys/restore-credentials.sh`. Private keys never leave
  the trusted local environment or enter GitHub-hosted CI.

### Automated QEMU smoke test (GitHub Actions)

`.github/workflows/qemu-smoke.yml` runs a hosted QEMU smoke test on demand
(Actions -> QEMU smoke test -> Run workflow):

- Downloads the published release via `scripts/fetch-image.sh --stream`, so
  signed metadata, per-chunk hashes, and the full ISO are verified before boot.
- Runs direct-kernel serial smoke (`direct`), OVMF/UEFI boot with screenshots
  (`uefi`), or both (`all`, default). The UEFI harness sends Enter to select the
  default Debian live entry, polls asynchronous `screendump` files before PNG
  conversion, and OCRs strict boot/login markers.
- Prefers usable `/dev/kvm` and falls back to TCG; installs `qemu-system-x86`,
  OVMF, `libarchive-tools`, Pillow, and OCR tools.
- OCRs UEFI screenshots for Debian live boot/login markers and uploads
  screenshots, serial/QEMU logs, and `logs/run/uefi-ocr.txt` as artifacts for
  7 days.

The workflow is read-only (`contents: read`), needs no signing secrets, and
tests only the published release; it does not cover physical USB firmware or
hardware. Manual UI dispatch needs `actions:write`; a token with `contents:write`
can trigger the same workflow via `repository_dispatch` with
`event_type=qemu-smoke` and `client_payload` fields `version`, `profile`, `mode`,
`uefi_wait`. The same harness can run locally against any ISO:

```bash
python3 testbed/run-qemu-smoke.py --iso out/ai-pendrive-0.1.0-core-amd64.iso \
  --mode all --accel auto
```

### Write workflow

```bash
# verify device path first; this destroys the target device
lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN,TYPE
bash scripts/write-usb.sh --device /dev/sdX \
  --iso out/ai-pendrive-0.1.0-core-amd64.iso --sha256 <release-sha256> \
  --with-persistence rest
```

`--with-persistence rest|8G` adds and formats the LUKS2 authenticated-integrity
+ Btrfs partition 2 after writing the ISO (requires at least 256 MiB free beyond
the ISO); `--persistence-key FILE` can supply a key file instead of an
interactive passphrase. The script refuses mounted disks/partitions, partitions
(whole disk or loop only), smaller targets, insufficient persistence space,
hash mismatches, and non-/dev paths; it shows the device identity and requires
typing `WRITE /dev/sdX` unless the explicit `--yes-destroy-device` flag is
supplied (non-interactive use requires the flag). No write tool may run
automatically or guess a device path. Hardware writes require explicit user
confirmation in the current session.

### Package contents

See `ARCHITECTURE.md` Section 11 for the full package/tooling inventory and
`TOOLS-AND-APPLICATIONS.md` for the categorized GUI/TUI application catalog
(intended for Markdown readers such as glow/mdcat or any viewer):

- Base: Debian 13 live, Xfce default, plus KDE Plasma Wayland, Sway, Hyprland;
  window modes Free (default KDE-like), Floating, Tiled, and WM-specific layouts.
- AI: Pi and OpenCode only initially, sharing one universal rules/config tree.
- Browsers: Google Chrome, Chromium, ungoogled-chromium, Brave, Tor Browser.
- Providers: Proton, RiseupVPN, Tor, Cloudflare WARP, Tor-over-VPN
  (`tor+vpn`), VPN-over-Tor (`vpn+tor`, TCP transport); direct host path;
  Tailscale installed but disabled at boot.
- DNS: Quad9 DoH/DoT default; Cloudflare, Google, Mullvad, NextDNS, custom, and
  explicit ISP DNS selectable; never automatic DHCP/ISP DNS.
- Apps: Telegram, Discord, Element + Matrix clients, Signal, WeeChat (no irssi),
  Vim default TUI editor, Yazi/ranger/nnn/mc, VSCodium + VS Code side by side,
  Cursor/Zed/JetBrains/Android Studio options, LibreOffice/Okular/Zathura/
  Calibre/Pandoc, lightweight image viewers, image/video/music tools, remote
  desktop (Remmina/RustDesk/TigerVNC), and sharing tools (LocalSend/KDE
  Connect/BlueZ/Blueman/OBEX/MTP/libimobiledevice).
- VMs/compat: QEMU/KVM/libvirt/virt-manager, OVMF/swtpm, Windows/Linux/Android/
  Hackintosh guests on internal/external/pendrive storage; Wine/Proton/Bottles/
  Lutris.
- Dev: C/C++, Rust, JS/TS, Python, Java, Kotlin, PHP, HTML/CSS, SQL/databases,
  Android SDK/NDK/emulator, Linux/BSD/Qubes/Debian/Gentoo build tooling, Apple
  cross-build notes.
- Runtime: `ai-net`, `ai-dns`, `ai-vault`, `ai-run`, `ai-browser`, `ai-agent`,
  `ai-app`, `ai-control`, `ai-chooser`, `ai-wallpaper`, `ai-share`, `ai-mount`,
  `ai-vm`, `ai-compat`, `ai-rdp`, `ai-remote`, `ai-stick`, `ai-tray`.

## Boot and First Use

### Boot menu and Secure Boot

UEFI Secure Boot is implemented as shim → Debian-signed GRUB → project-MOK-
signed UKI → kernel/initrd/cmdline embedded in the UKI → dm-verity root. Each
boot mode and IPv6/MAC override is a separate UKI with the root hash embedded;
signed builds leave `/live/vmlinuz` unsigned so Secure Boot cannot bypass the
UKI chain via an edited `grub.cfg`. Public MOK enrollment media is under
`/live/mok/` on the ISO and `/etc/ai-pendrive/boot-signing-cert.der` in the
rootfs; MOK enrollment itself is a manual one-time firmware/shim step. Hosted
unsigned builds still create all UKIs and verity sidecars but report reduced
assurance when Secure Boot/root signatures are not active; physical Secure Boot
firmware and hardware validation remain manual (see Limitations).

If Secure Boot is enabled and the project certificate is not yet trusted:

1. Enter firmware setup or the one-time boot menu.
2. Select the USB device and start MOK/certificate enrollment if prompted.
3. Enroll the project public certificate from the provided enrollment medium.
4. Reboot with Secure Boot enabled and verify the signed image starts.
5. If the image is tampered with or option overrides are unsigned, boot must
   refuse or report failure rather than silently downgrade.

### Boot modes (menu entries and runtime helper)

`scripts/build/inject-boot-menu.py` builds per-profile UKIs and injects GRUB
`chainloader` entries for Ephemeral (default), Persistent, Snapshot, Rescue,
Wipe, plus IPv6/Stable MAC/Permanent MAC override entries. `ai-boot-setup`
reads `ai.mode=`, `ai.ipv6=`, and `ai.mac=` from `/proc/cmdline`, detects
Secure Boot from EFI variables, records signed dm-verity intent from the kernel
command line, writes `/run/ai-pendrive/boot.env` and
`/etc/ai-pendrive/boot-mode.env`, applies IPv6 deny/override sysctls, and
configures NetworkManager MAC policy. `ai-tray --status` and `ai-stick status`
show Secure Boot, root integrity, and a reduced-assurance warning unless
Secure Boot and signed dm-verity are both active (this is a status report, not
hardware attestation). `ai-persistence` implements explicit format/unlock/lock,
loads the boot state so Snapshot mounts read-only, resolves
`/dev/disk/by-label/AI_PERSISTENCE` targets, and binds `@home`/`@state`.
Rescue mode masks network/display units for that boot only; Wipe mode records
an explicit pending marker and never erases automatically (`ai-persistence wipe
--yes-destroy` remains required). IPv6/MAC override tokens are signed as
`ai.sig.<name>=` inside signed UKI command lines and verified by `ai-boot-setup`
against `/etc/ai-pendrive/boot-signing-cert.pem`; unsigned or mismatched
overrides are ignored and fail closed.

- **Ephemeral** — no persistent writes; RAM-only session.
- **Persistent** — unlock LUKS2 encrypted Btrfs persistence, normal workstation.
- **Snapshot** — mount persistent data read-only for the session.
- **Rescue** — multi-user target with recovery tools; network/display services
  masked for this boot; encrypted persistence available after manual unlock.
- **Wipe** — explicit, heavily confirmed erase of persistence (never default;
  the menu entry only records the request and requires `ai-persistence wipe
  --yes-destroy`).

### Security defaults and boot overrides

- IPv6 is **blocked by default in all modes** by
  `/etc/sysctl.d/90-ai-ipv6.conf` and `ai-boot-setup`. Enable per boot only via
  the IPv6 override menu entry (`ai.ipv6=1`).
- Wi-Fi/Ethernet MAC is randomized by default through
  `/etc/NetworkManager/conf.d/90-ai-defaults.conf`; stable/permanent MAC is a
  per-boot override (`ai.mac=stable|permanent`).
- DNS defaults to Quad9 DoH/DoT through
  `/etc/systemd/resolved.conf.d/90-ai-dns.conf`; NetworkManager uses
  systemd-resolved and never DHCP/ISP DNS.
- IPv6/MAC override tokens carry RSA/SHA-256 signatures (`ai.sig.ipv6`,
  `ai.sig.mac`) in signed builds and are enforced fail-closed by
  `ai-boot-setup`; unsigned/edited override values are ignored with a warning.
  Boot menu entries are backended by per-profile signed UKIs in signed builds;
  `/live/vmlinuz` remains unsigned so Secure Boot selects the signed UKI chain.

## Daily Use

### Shells

- fish is the default interactive shell: the live-build hook sets
  `DSHELL=/bin/fish`, writes the skeleton fish config, and updates an existing
  `user` account; bash remains the fallback.
- `ai-shell` selects `--fish` (default, falls back to bash), `--bash`, or
  `--rescue` (`bash --norc --noprofile`).
- Planned fish tweaks: conditional `NODE_OPTIONS` heap size, vault-aware provider
  key loading, no plaintext keys by default.

### Runtime commands (implemented helper subset and planned interface)

Runtime helper sources live in `config/includes.chroot/usr/local/bin/ai-*` with
shared `/usr/lib/ai-pendrive/common.sh`; state defaults to `/run/ai-pendrive`.
Offline coverage lives in `testbed/test-runtime-helpers.sh`.

Implemented helper subset (minimal/partial where noted):

- `ai-vault init|unlock|lock|status|list|get|add|remove|env` — OpenSSL AES-256
  encrypted vault; session material only in `$XDG_RUNTIME_DIR/ai-vault`
  (auto-lock pending).
- `ai-dns status|print|set|test` — Quad9 default; Cloudflare, Google, Mullvad,
  NextDNS, custom, explicit ISP profiles; state in `/etc/ai-pendrive/dns.env`.
- `ai-boot-setup`, `ai-persistence-autostart`, `ai-persistence
  status|format|unlock|lock|wipe` — boot state, IPv6/MAC policy, explicit
  LUKS2/Btrfs persistence actions with `--device` and `--yes-destroy`.
- `ai-mount list|mount <dev> [--ro]|unmount <dev>` — explicit user mount only,
  never auto-mounts.
- `ai-net up direct|airgap|tor|vpn:<provider>`, `down`, `status`, `import-vpn`,
  `test-dns`, `test-leak` — minimal provider/netns implementation; full
  nftables/kill-switch hardening remains planned.
- `ai-run --egress <profile> -- <cmd>`, `ai-browser` (per-egress profile dir),
  `ai-agent status|env`, `ai-app`, `ai-chooser open|list|add`,
  `ai-wallpaper list|set|cycle`.
- `ai-repo list|show|status|enable <id> [--yes]|disable <id>`,
  `ai-checkpatch`, `ai-mock`, `ai-catalyst` — optional repository profiles
  (official Debian backports, Qubes OS domU, Google Android cmdline-tools,
  Fedora mock, Gentoo Catalyst, kernel checkpatch); see "Optional software
  repositories and isolated builders" below.
- `ai-storage status|check|prune` — bounded journal/log usage and disk-space
  check/prune helper for agent workloads; `ai-stick install-usb` launches the
  Debian live installer to install the live system onto a target USB/disk as
  an updateable full system.
- `ai-control` (current Zenity/TUI subset), `ai-tray` status/launcher,
  `ai-shell`, `ai-firstboot`, `ai-share` status/launchers, `ai-stick`
  status/persistence wrappers, `ai-vm` (see virtualization section), and
  `ai-compat status|run|prefix`.

The full planned interface follows:

| Command | Purpose |
|---|---|
| `ai-net up proton [app]` | Start a fail-closed egress namespace for Proton |
| `ai-net up riseup [app]` | Start RiseupVPN namespace after validation |
| `ai-net up tor [app]` | Start Tor egress usable by any app |
| `ai-net up warp [app]` | Start Cloudflare WARP egress |
| `ai-net up tor+vpn:<provider> [app]` | Tor-over-VPN: app → VPN → Tor |
| `ai-net up vpn+tor:<provider> [app]` | VPN-over-Tor: app → Tor → VPN (TCP transport only) |
| `ai-net up direct [app]` | Run app on the direct host path |
| `ai-net up airgap [app]` | Run app with no network |
| `ai-net down [id]` | Tear down an egress namespace |
| `ai-net status` | Show namespaces, routes, DNS, IPv6/MAC state |
| `ai-net test-leak` | Run DNS/route/IPv6/egress leak checks |
| `ai-dns status\|set <profile> <resolver>` | Show/choose resolver (Quad9 default; never auto ISP DNS) |
| `ai-dns test` | Verify resolver identity and no DHCP/ISP fallback |
| `ai-vault init` | Create encrypted vault |
| `ai-vault unlock` | Unlock vault for session |
| `ai-vault add <name>` | Add a credential |
| `ai-vault remove <name>` | Remove a credential |
| `ai-vault lock` | Clear materialized key material |
| `ai-vault list` | List credential names (not values) |
| `ai-run --egress <p> --app <cmd>` | Run arbitrary app in chosen egress |
| `ai-browser --egress <p> --browser <name>` | Launch isolated browser |
| `ai-agent --harness <pi\|opencode> --egress <p>` | Launch AI agent |
| `ai-app list` / `ai-app add <name>` | Show or install deferred apps |
| `ai-control` | GUI control center for all operations |
| `ai-chooser` | Apply application/theme/wallpaper chooser selections |
| `ai-wallpaper next\|prev\|random\|auto` | Shared wallpaper cycling for all desktops/WMs |
| `ai-share send <target> <file>` | Share via Bluetooth/Wi-Fi/USB; GUI uses context menu |
| `ai-mount list\|ro <dev>\|rw <dev>\|umount <dev>` | User-initiated mount/unmount; devices visible unmounted |
| `ai-vm list\|create\|start\|stop` | Manage Windows/Linux/Android/Hackintosh VMs and storage |
| `ai-compat add <exe>` | Launch/install Windows app via Wine/Proton/Bottles/Lutris |
| `ai-rdp [profile]` | Launch remote desktop (Remmina/RustDesk/VNC) |
| `ai-remote --mac <host>` | Connect to macOS host for Apple builds/tests |
| `ai-stick status\|mount\|umount\|backup\|wipe` | Manage USB storage/backups |
| `ai-tray` | Tray/StatusNotifier indicator for providers and vault |

Commands that stop/wipe services or storage require explicit user action and
must never run automatically at boot.

### GUI control, context menus and DNS

- Current `ai-control` implements a small Zenity/TUI menu for browser/Tor
  browser launch, DNS profile selection, vault init/unlock/lock/status,
  persistence status/unlock/lock, software repositories (list/show/enable/
  disable with risk review and confirmation), storage/log status/check/prune,
  install-to-USB launcher, device listing, chooser, wallpaper cycle, and
  status. The complete page set, `ai-tray` SNI/panel
  integration, and desktop/file-manager context menus remain planned.
- Everything in the command table is reachable through `ai-control` pages,
  `ai-tray` menus, and right-click context menus (desktop, file manager, device
  icons, images, documents, media, archives). TUI/CLI is the complete fallback.
- Network Doctor shows current egress, resolver, leak-test results, and warnings.
- **DNS:** default is Quad9 DoH/DoT. UI/text config lets you select Cloudflare,
  Google, Mullvad, NextDNS, custom DoH/DoT/plain, or explicitly labelled ISP
  DNS. Automatic DHCP/ISP DNS and silent fallback are never used; if the chosen
  resolver fails, DNS fails closed with a visible error.
- **VPN-over-Tor** requires a TCP-capable VPN transport/proxy; WireGuard UDP over
  Tor fails closed with an explanatory dialog. **Tor-over-VPN** remains a
  separate profile.

### Remote desktop, sharing and compatibility

- `ai-control` → Remote Desktop launches Remmina/FreeRDP, RustDesk, or TigerVNC/
  wayvnc; server daemons are disabled until explicitly enabled.
- Sharing: right-click a file/image → `Share via Bluetooth`, `Share on Wi-Fi/LAN`
  (LocalSend/KDE Connect/PairDrop), or USB device transfer (Android MTP, iPhone
  libimobiledevice); CLI fallback `ai-share`/croc/qrcp. iPhone Bluetooth file
  transfer limits are documented.
- VMs: `ai-vm`/GUI creates Windows, Linux, Android, or Hackintosh guests using
  internal, external, or second-pendrive storage when mounted; QEMU/KVM, OVF/EFI,
  TPM, virtio, SPICE, optional VFIO/Looking Glass; no auto-mount or auto-start.
- Windows apps: launch with Wine/Proton/Bottles/Lutris via `ai-compat`; use a
  GPU-passthrough VM for stronger isolation. No Windows/macOS/Android media is
  bundled.

### Virtualisation and live-build testing

Every non-core profile now layers `profiles/shared/virtualization.list.chroot`:
QEMU/KVM (`qemu-system-x86`, ARM/RISC-V/misc, `qemu-utils`, `qemu-user`),
libvirt (`libvirt-daemon-system`, clients, QEMU driver, default network),
`virt-manager`, `virtinst`, `virt-viewer`, SPICE (`spice-client-gtk`,
`spice-vdagent`), UEFI (`ovmf`, `ovmf-ia32`), `swtpm`/`swtpm-tools`,
`libguestfs-tools`/`guestfish`, `osinfo-db`, `libosinfo-bin`, `dnsmasq-base`,
`bridge-utils`, `xorriso`, `mtools`, `squashfs-tools`, and disk tools.
`libvirtd` is disabled at boot; start it only on user action with
`ai-vm start`.

`dev`, `android`, and `desktop-*` profiles also append
`profiles/shared/live-build-tooling.list.chroot` and `android-dev.list.chroot`:
Linux/Debian build tooling (`build-essential`, clang/LLVM/LLD, kernel headers
and `linux-source`, `debootstrap`, `mmdebstrap`, `pbuilder`, `sbuild`,
`live-build`, `rpm`, `bmake`, `sparse`, `coccinelle`, GRUB/syslinux live-build
tools) and Android SDK/build tools (`android-sdk`,
`android-sdk-build-tools`, `android-sdk-platform-tools`, `adb`, `fastboot`,
`gradle`, `kotlin`, `default-jdk`, `android-udev-rules`).
Debian's snapshot does not ship the proprietary Google Android Emulator, NDK,
or modern API platform images; SDK command-line tools are installed and the
emulator/AVD/system image can be added post-boot via Android Studio or
`sdkmanager`. `ai-vm android status|start <avd>` reports KVM readiness, lists
AVDs when `emulator` is installed, and fails clearly when it is missing.
Qubes dom0/builder packages are not available in Debian trixie and are never
installed in the live image; use a dedicated Qubes builder VM/container on the
Qubes host, with the generic Debian/RPM/QEMU tooling above for guest builds.

`ai-vm check` reports KVM, QEMU, libvirt, virt-install, virt-manager,
virt-viewer, swtpm, and OVMF readiness. `ai-vm create --name <vm> --iso <path>
[--memory 4096] [--vcpus 2] [--disk-size 20G] [--dir <already-mounted-storage>]`
launches a user-supplied Linux/Windows/Android/Qubes ISO from local or
user-mounted storage with QEMU/KVM, UEFI/OVMF, virtio disk/network, and SPICE;
it never auto-mounts or relocates storage. `ai-vm list|start|stop|manager`
manage libvirt only on explicit user action. Full guest validation, NDK/AVD
images, and Qubes-specific build notes remain pending Phase 5 items.

### Optional software repositories and isolated builders

`ai-repo` manages optional repository/tool profiles shipped under
`/usr/share/ai-pendrive/repos/` (source copy:
`config/includes.chroot/usr/share/ai-pendrive/repos/README.md`). Use the GUI
(`ai-control` -> Software repositories), TUI (`ai-control`, option 10), or CLI:
`ai-repo list`, `ai-repo show <id>`, `ai-repo enable <id> [--yes]`, and
`ai-repo disable <id>`. Apt profiles only write a signed
`/etc/apt/sources.list.d/ai-repo-<id>.sources`; enabling never installs
packages. Disabling removes the apt source and marks the profile disabled, but
never uninstalls packages or deletes downloaded SDK/container files. State is
stored under `/etc/ai-pendrive/repos/<id>.state`, falling back to the profile
`DEFAULT`. High/medium-risk profiles print full risk text and require an
interactive `yes` or `--yes` (the GUI shows `ai-repo show <id>` and a
confirmation question first).

| ID | Kind | Default | Official source / trust root | Notes |
|---|---|---|---|---|
| `debian-backports` | apt | enabled | `https://deb.debian.org/debian` `trixie-backports` (`main contrib non-free-firmware`), signed by `/usr/share/keyrings/debian-archive-keyring.gpg` | Official Debian archive. Pinned snapshot has `hyprland` `0.55.2+ds-1~bpo13+1` and matching `libhypr*`; backports are `NotAutomatic` so normal upgrades stay on stable; use `apt -t trixie-backports` for explicit installs. `desktop-hyprland` builds with `--backports true` so image build resolves it from the pinned snapshot's backports suite. Low risk; newer kernels/libs may be pulled by explicit backports installs. |
| `qubes-os` | apt | disabled | `https://deb.qubes-os.org/r4.3/vm/` suite `trixie` component `main`; key `/usr/share/keyrings/ai-qubes-os.gpg`, official `qubes-release-4.3-debian.asc` dearmored, fingerprint `1B49 6066 C096 FE93 D4CF 0A6E 7204 1590 0AB8 C804` | Official Qubes OS 4.3 Debian trixie **domU** packages (Qubes agent/qrexec/GUI/audio/network helpers). Not dom0/builder packages and not for a normal live image: enable only inside a dedicated Qubes template/HVM/builder VM, review packages, and never install dom0 packages in the live image. Adding an apt signing key trusts its repo as root; high risk, disabled by default. |
| `google-android` | sdk | disabled | `https://dl.google.com/android/repository/commandlinetools-linux-17093898_latest.zip`; SHA-1 `004febf4fc1c08a429c3a8bb9811ce5b48c69652` from Google's `repository2-3.xml` | Official Google cmdline-tools only, extracted to `/opt/ai/tools/android-sdk/cmdline-tools/latest` with `sdkmanager`/`avdmanager` wrappers in `/usr/local/bin` and env in `/etc/profile.d/ai-android-sdk.sh`. Then run `sdkmanager --licenses` (proprietary Android SDK License Agreement) and explicitly install e.g. `platform-tools`, `build-tools`, `platforms`, `emulator`, `ndk`, and a system image; `ai-vm android` searches `/opt/ai/tools/android-sdk/emulator/emulator`. Multi-GB downloads, SHA-1 is collision-weak (trust hinges on Google HTTPS), emulator needs KVM; high risk, disabled by default. |
| `fedora-mock` | container | disabled | Official `registry.fedoraproject.org/fedora:44` + Fedora `mock`; `fedora-mock.Containerfile` builds local image `ai-pendrive/fedora-mock:44` on first `ai-mock` use | `mock` is Fedora's official RPM builder and not packaged in Debian trixie. `ai-mock [mock args]` runs `mock` in a rootless Podman container (`--privileged` as required by Fedora mock docs; Podman caps it at user privileges) with the current directory bind-mounted at `/rpmbuild` (e.g. `ai-mock -r fedora-44-x86_64 ./pkg.src.rpm`). First run downloads/builds the image; container shares the host kernel and is not safe for untrusted SRPMs (use a VM). Medium risk, disabled by default. |
| `gentoo-catalyst` | container | disabled | Official `docker.io/gentoo/stage3@sha256:b9fdc2fde5005e888c7a1a04bd788c5c92dc542625bd46429e82e83c0ab099e3` + Portage `dev-util/catalyst`; `gentoo-catalyst.Containerfile` builds local image on first use | Catalyst is Gentoo Release Engineering's official stage/live builder. First use syncs Portage and emerges catalyst (large/slow); `ai-catalyst` runs it `--privileged` with the workspace mounted at `/build` (root-like chroots inside the container). Untrusted ebuilds/overlays need VM isolation. High risk, disabled by default. |
| `kernel-checkpatch` | builtin | enabled | Debian `linux-source` / kernel.org `scripts/checkpatch.pl` | Build hook extracts `checkpatch.pl`, `spelling.txt`, and `const_structs.checkpatch` from `/usr/src/linux-source-*.tar.xz` into `/usr/local/share/ai-pendrive/checkpatch`. `ai-checkpatch <args>` runs the script with `--no-tree`; disabling makes the wrapper fail closed. No third-party repo/key is added. Low risk; style checker has false positives/negatives. |

Offline coverage for repository profiles, signed source generation, state
switching, confirmation rules, SDK checksum flow, container wrapper command
construction, and checkpatch wrapper is in `testbed/test-repo-tools.sh`
(wired into `.github/workflows/ci.yml`).

### Pre-build software selection (HTML groups/categories)

Before building the ISO, open `config/chooser/software-groups.html` in a
browser. It lists software groups/categories with multiple checkbox options
per category (desktop environment, file managers, editors, browsers,
office/media, communication/sharing, languages, kernel/build tooling, builder
repositories, Android SDK, virtualization/containers, AI runtime). Defaults are
pre-checked (Xfce + full agentic-AI/workstation set). Select the options you
want, then press **Save software-selection.json** (uses the browser file picker
where supported, otherwise downloads the file) and save/copy it to
`config/software-selection.json` in the repository. The build reads that file,
validates every option against `config/chooser/software-catalog.json`, generates
the live-build package list + selected repository profiles, and includes only
the selected optional software. Core live-boot, kernel, hardware firmware,
storage/encryption, installer launcher, log/space limits, and `ai-*` commands
are always included. If `config/software-selection.json` is absent, legacy
profile package lists are used. Offline coverage is in
`testbed/test-selection-and-kernel.sh`.

### Kernel/hardware verification and firmware layer

The build appends `profiles/shared/hardware-support.list.chroot` to every
profile (including core): full firmware sets, Intel/AMD microcode,
`cryptsetup-initramfs`, NTFS/exFAT/FUSE/LVM/mdadm, WireGuard/OpenVPN tools,
`perl`, `debian-installer-launcher`, and rootless Podman/Buildah/Skopeo/
Distrobox stack. A build hook validates `/boot/config-*` against
`/usr/share/ai-pendrive/kernel/required-config.txt` (dm-crypt/integrity/verity,
squashfs/overlay/btrfs, namespaces/cgroups/seccomp, KVM/VFIO/IOMMU,
virtio/vsock, Xen, DRM/audio/wireless/Bluetooth modules) and fails the build if
the installed Debian kernel lacks required options. `initramfs-tools` uses
`MODULES=most` plus the Debian live-boot hook's explicit dm-verity/squashfs/
loop/overlay/USB/network modules. Repository wrappers fail fast with actionable
messages when their prerequisites are missing (Podman for mock/Catalyst, Java
for Google SDK, extracted checkpatch for kernel-checkpatch); `kernel-checkpatch`
is disabled by default and the shipped software selection enables it with
`linux-source` + `perl`.

### Installed full-system USB mode, updates and storage limits

The ISO is built with `lb config --debian-installer live`, adding Debian
live-installer to the boot menu, and includes `debian-installer-launcher`.
Boot the ISO and choose the installer (or run `sudo ai-stick install-usb` /
the "Install AI Pendrive to USB" desktop menu entry while live) to install the
live system onto a **different** target USB/disk as a normal updateable Debian
system. Installed mode has a writable root filesystem (apt update/upgrade works
against normal Debian binary mirrors; live-build pins only bootstrap/chroot
build inputs to the snapshot). The same image also remains a bootable live USB
with read-only squashfs + optional LUKS2/Btrfs persistence. `ai-boot-setup`
detects an installed boot (no `boot=live`) as `AI_MODE="installed"` and skips
live persistence autostart; live modes remain ephemeral/persistent/snapshot/
rescue/wipe. Bounded log/space rules are shipped for agent workloads:
journald limits (`256M` system / `64M` runtime / 7-day retention, compressed),
logrotate caps for `/var/log/ai/*.log` (`25M`, 3 rotations), tmpfiles cleanup
for `/var/cache/ai`, and `ai-storage status|check|prune` (default minimum
2048 MB free; prunes journal to 256M/7d and old `/var/log/ai` files). Never
install onto the USB you are currently booting from; the installer handles
target selection manually.

### Documents, images, media, communication and editors

- Documents: LibreOffice, Okular, Zathura, Evince, Calibre; convert through GUI/
  context menu or CLI (`pandoc`, `libreoffice --headless --convert-to`,
  `ebook-convert`, Poppler, Tesseract OCR, ImageMagick).
- Images: lightweight scrollable viewer (qimgv/nomacs candidates; imv/nsxiv/feh
  alternatives; chafa/viu TUI) with broad codec support.
- TUI defaults: **Vim** is the default editor; Yazi is the default file-manager
  candidate; ranger/nnn/mc selectable; glow/mdcat/bat and pdftotext+less for
  documents.
- Communication: Telegram, Discord, Element + Matrix clients, Signal, WeeChat
  (no irssi), Mattermost in chooser; credentials from vault and selected egress.
- Editors: VSCodium and VS Code side by side where possible, Cursor, Zed,
  JetBrains Toolbox, Android Studio, Neovim/Helix/Emacs; AI plugins use vault
  credentials and chosen egress.

### AI harnesses

Pi and OpenCode are the only bundled harnesses initially. They receive identical
universal rules/config and read credentials from the vault; subsequent harnesses
can be installed from the booted pendrive later.

### Browsers

Initial browsers: Google Chrome, Chromium, ungoogled-chromium, Brave, Tor
Browser. Launching with `--egress` uses an isolated `--user-data-dir` per egress
and binds the browser process to the selected namespace.

### Desktops, window modes, wallpapers and chooser

Xfce is the default profile (works without GPU acceleration); KDE Plasma Wayland,
Sway, and Hyprland are supported desktop profiles. Final default desktop/theme
selection is deferred to the research/chooser phase (upstream docs, GitHub
activity, r/unixporn, wider web). All desktops show the same menu/theme,
context-menu actions, and `ai-tray` SNI/StatusNotifier fallback.

- **Window modes:** Free (default, KDE-like floating/snapping with optional
  tiling), Floating, Tiled, and WM-specific layouts. Switch via tray, context
  menu, or hotkeys.
- **Chooser:** open `config/chooser/applications.html` (or the CSV/XLSX in a
  spreadsheet) to select apps per category and add custom app name/link; apply
  via `ai-chooser`.
- **Wallpapers:** place images in `assets/wallpapers/`; all desktops/WMs read
  the folder. Use desktop/tray context menu, hotkey, or `ai-wallpaper` for
  next/previous/random and timed automatic cycling.

### Storage, device sharing and persistence

- Persistence is encrypted LUKS2 + Btrfs; unlock with passphrase (TPM optional).
  Losing the passphrase/recovery key means data is unrecoverable.
- Internal storage and user-mounted extra drives are accessible to desktop,
  CLI, apps, agents, and VMs through the same paths.
- **No auto-mount.** All detected storage appears in the file manager/device
  list unmounted. Click/primary action mounts read-write (with LUKS passphrase
  prompt if needed); right-click offers `Mount read-only`, `Mount read-write`,
  `Unmount`, and share actions. Current `ai-mount` implements explicit `list`,
  `mount <dev> [--ro]`, and `unmount <dev>` in TUI/CLI; file-manager
  click/right-click integration and `ai-stick verify/backup` remain pending.
- VM disks and large data can live on internal pendrive, external drives, or a
  second pendrive when space is available, but only after the user mounts it.
- Sharing uses context menu or `ai-share`; Bluetooth/Wi-Fi/LAN/USB listeners
  start only on user action.

### Tailscale

Tailscale is installed by default but **nothing auto-starts at boot**. After
boot, start it explicitly (for example with the planned `ai-net tailscale up`
or standard `systemctl`) and optionally enable persistence only if intended.

### Development

- Build C/C++, Rust, JS/TS, Python, Java, Kotlin, PHP, HTML/CSS, SQL/database
  projects from the booted pendrive.
- Android: Android SDK, NDK, and virtual Android emulator; KVM acceleration
  requires virtualization support; software rendering is slow fallback.
- Apple platform notes: macOS/Xcode-safe tips are included, but building and
  notarizing Apple targets requires a real Mac/macOS host (optionally reached
  through `ai-remote` over Tailscale).

## Verify, Backup, and Recovery

- Verify image integrity before first use: checksum and detached signature.
- Keep a backup of the LUKS2 header and recovery passphrase in a separate secure
  location; consider exporting vault backups separately.
- Snapshot/backup commands (planned): `ai-stick backup` (rclone) and Btrfs
  snapshots; remote configs stay under the encrypted vault/config path.
- Recovery: boot Rescue mode; if integrity verification fails, use a known-good
  image; if firmware/hardware is compromised, Secure Boot alone cannot attest it.
- Wipe: boot Wipe mode or `ai-stick wipe` only after explicit confirmation.

## Troubleshooting

| Symptom | Check |
|---|---|
| Secure Boot refuses boot | Verify project certificate/MOK enrollment and signed image hash |
| Boots but rootfs verification fails | Image/rootfs was modified or media is corrupt; recreate verified USB |
| No IPv6 | Expected default; use signed boot override if genuinely required |
| VPN/Tor app has no network | Expected fail-closed behavior; check `ai-net status` and logs |
| Browser opens under wrong egress | Confirm distinct `--user-data-dir` was created and namespace is active |
| Tailscale not running | Expected; start it after boot manually |
| Extra drive not visible | Expected: device icons are visible but unmounted; click the device (RW) or right-click → Mount read-only |
| DNS fails / no DNS | Expected fail-closed if selected resolver is unreachable; check `ai-dns test` and Network Doctor; it will not fall back to ISP/DHCP DNS |
| VPN-over-Tor fails | WireGuard UDP cannot traverse Tor; use a TCP-capable VPN transport or choose Tor-over-VPN |
| iPhone share fails over Bluetooth | iOS does not support Android-style OBEX file transfer; use LocalSend/PairDrop or USB libimobiledevice |
| VM will not start | Check VM disk storage is mounted and space is available; external VM storage is never auto-mounted |
| Android emulator slow | Enable KVM/virtualization or use a physical device |

## Limitations

- Secure Boot/dm-verity authenticate software and persistence; they cannot attest
  firmware/hardware or protect against physical coercion.
- Provider account limits and content policies are enforced by providers, not by
  this OS or its AI configuration.
- RiseupVPN namespace containment remains unverified until QEMU testing.
- Apple builds require macOS/Xcode on a Mac; Hackintosh/macOS guests need
  compatible hardware, user-supplied media, and Apple licensing compliance.
- VPN-over-Tor depends on a TCP-capable VPN transport; WireGuard UDP through Tor
  is not supported. iPhone Bluetooth file transfer is limited; use Wi-Fi/USB.
- Windows and Android guest media are user-supplied; GPU passthrough depends on
  hardware/IOMMU support.
- `v0.2.4-desktop-xfce` is the latest cloud-built and KVM-smoke-validated ISO
  (direct + UEFI) and includes the Phase 1 UKI/verity/partitioning pipeline;
  `v0.2.2`/`v0.2.1`/`v0.1.0-core` are historical. Phase 1 signed UKI assembly,
  persistence partitioning, and boot-mode helpers are implemented and covered
  by offline/assembly tests; the hosted build is unsigned baseline, so physical
  Secure Boot/MOK signed-hardware validation remains a manual follow-up; later
  roadmap phases (egress providers, GUI/tray parity, physical hardware) remain
  pending.
- Pinned Debian trixie snapshot main has no `hyprland`, Qubes packages, Google
  Android Emulator/NDK/platforms, `mock`, `catalyst`, or `checkpatch` package.
  The image integrates official sources through `ai-repo` and the pre-build
  software selection: official Debian backports supplies Hyprland, kernel
  checkpatch is extracted from `linux-source`, and profiles configure the Qubes
  OS domU repo, Google Android cmdline-tools, Fedora mock, and Gentoo Catalyst
  containers. Enabling a repo never installs packages unless explicitly selected
  in `software-selection.json` (Google cmdline-tools selection downloads into the
  ISO; license acceptance remains required at runtime); Qubes is for dedicated
  template/builder VMs only; mock/Catalyst share the host kernel and need VM
  isolation for untrusted inputs. Installed-to-USB mode is available through
  Debian live-installer but Secure Boot/MOK enrollment for the installed system
  and hardware validation remain incomplete; `v0.2.4-desktop-xfce` passed cloud
  build + QEMU/KVM smoke for the Phase 1 UKI/verity/partitioning and runtime layers.
