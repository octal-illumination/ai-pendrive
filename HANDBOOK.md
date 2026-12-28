<!-- HTML sibling: regenerate ONLY via the workspace docs generator script — Rule 18c left-aligned CSS. Never hand-roll pandoc. -->
# Portable AI Workstation USB — Handbook

> **Note:** All documentation and code in this project are purely AI-generated.

## Status

This handbook describes the current and planned user/developer interface. The
architecture, specification, roadmap, scaffold, chooser assets, backup tooling,
signing-key tooling, pinned Debian 13 build environment, minimal `live-build`
core configuration, Phase 1 integrity/signing helpers, and chunked GitHub-release
pipeline exist. The published `v0.1.0-core` release is a minimal unsigned core
baseline built on hosted GitHub runners; runtime tools, end-to-end signed UEFI
boot validation, LUKS2 partitioning/write-USB flow, and boot modes remain
**not implemented yet**. Commands marked **(planned)** are the intended
interface and will be implemented in later roadmap phases.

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

`scripts/build/assemble-iso.sh` always runs `make-verity.sh` on the profile
`filesystem.squashfs`, producing `.verity`, bare-hex `.roothash`, and (when
local signing material exists) `.roothash.p7s`. If
`config/signing/boot-signing-cert.pem`, `secrets/signing/boot-signing.key`, and
optional `secrets/credentials/mok.pass` are present, assembly also signs
`/live/vmlinuz` and any `EFI/Linux/*.efi` UKI with `sign-boot.sh`, copies public
MOK media to `/live/mok/`, and adds `dm-verity-enforce-roothash-signature` to
GRUB kernel lines. Hosted CI has no private key, so its assembled ISO stays
unsigned and does not enforce root-hash signatures.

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
```

`make-persistence.sh` refuses missing destructive confirmation, targets under
256 MiB, ambiguous block devices, mounted targets, and non-root runs; it never
auto-guesses a device or auto-mounts external storage. Offline stub tests run
via `bash testbed/test-phase1-helpers.sh` and
`bash testbed/test-assemble-iso.sh`.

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

### Planned write workflow

```bash
# (planned — verify device path first; this destroys the target device)
lsblk -o NAME,SIZE,MODEL,TRAN
bash scripts/write-usb.sh /dev/sdX out/ai-pendrive-0.1.0-amd64.iso
```

No write tool may run automatically or guess a device path. Hardware writes
require explicit user confirmation in the current session.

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

The target design is UEFI Secure Boot enabled via shim/GRUB/UKI and the project
MOK certificate, plus a clear reduced-assurance non-Secure-Boot path. The
assembly scripts now support signed local builds and MOK enrollment media, but
the signed secure-boot image has not yet been built and hardware/QEMU validated
end-to-end; published hosted builds remain unsigned baselines.

If Secure Boot is enabled and the project certificate is not yet trusted:

1. Enter firmware setup or the one-time boot menu.
2. Select the USB device and start MOK/certificate enrollment if prompted.
3. Enroll the project public certificate from the provided enrollment medium.
4. Reboot with Secure Boot enabled and verify the signed image starts.
5. If the image is tampered with or option overrides are unsigned, boot must
   refuse or report failure rather than silently downgrade.

### Boot modes (planned)

- **Ephemeral** — no persistent writes; RAM-only session.
- **Persistent** — unlock LUKS2 encrypted Btrfs persistence, normal workstation.
- **Snapshot** — boot persistent data read-only or as a temporary snapshot layer.
- **Rescue** — minimal recovery shell/tools; encrypted persistence available.
- **Wipe** — explicit, heavily confirmed erase of persistence (never default).

### Security defaults and boot overrides

- IPv6 is **blocked by default in all modes**. Enable it only through the signed
  boot menu option.
- Wi-Fi/Ethernet MAC is randomized by default. Select the signed stable/permanent
  MAC boot option only when needed.
- Unsigned boot parameters are ignored by the signed Secure Boot configuration.

## Daily Use

### Shells

- fish is the default interactive shell using the current fish profile.
- bash is the fallback shell and rescue shell (`ai-shell` planned option).
- Planned fish tweaks: conditional `NODE_OPTIONS` heap size, vault-aware provider
  key loading, no plaintext keys by default.

### Runtime commands (planned interface)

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
  `Unmount`, and share actions. `ai-mount`/`ai-stick` are TUI fallbacks.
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
- No image, runtime tools, or build scripts exist yet; this handbook is the
  approved planned interface and will be updated as each roadmap phase lands.
