<!-- HTML sibling: regenerate ONLY via the workspace docs generator script — Rule 18c left-aligned CSS. Never hand-roll pandoc. -->
# Portable AI Workstation USB — Specification

> **Note:** All documentation and code in this project are purely AI-generated.

## 1. Problem Definition and Root Cause

A portable, privacy-respecting, secure development workstation is needed for
running AI agent harnesses (Pi and OpenCode initially), browsers, dev toolchains,
and Android development from a single signed, encrypted USB pendrive.

The project exists because a normal live USB loses state, mixes untrusted
network paths with agent traffic, relies on unverified boot/root content, and
forces users to choose between portability and a durable encrypted environment.
The root cause is the lack of an integrated image where boot integrity, encrypted
persistence, per-egress network isolation, universal storage, and AI configuration
are designed together rather than bolted on separately.

## 2. Architecture Decisions

Full component design, data flow, pseudocode, and package inventory live in
`ARCHITECTURE.md`. This section records WHAT was chosen and WHY.

### 2.1 Decision Matrix

| Area | Decision | Rationale |
|---|---|---|
| Base image | Debian 13 (trixie) with `live-build` | Stable tooling, reproducible live image, broad package availability |
| Target | x86_64 UEFI/BIOS, systemd, apt | Target hardware compatibility; single supported build target initially |
| Persistence | LUKS2 authenticated encryption + Btrfs subvolumes | Confidentiality and tamper-evident persistence; snapshots and quotas |
| Root integrity | Signed read-only root + dm-verity | Reject tampered rootfs when Secure Boot is enabled |
| Secure Boot | Signed shim/GRUB/UKI chain, custom MOK/enrollment; image also boots with Secure Boot disabled | Tamper-resistant default without locking out non-SB firmware |
| Secure Boot caveat | Firmware/hardware attestation is out of scope | Image can attest boot artifacts, not BIOS/firmware or physical hardware |
| IPv6 | Denied by default in all modes; override via signed boot option | Avoid accidental IPv6 leaks; user can opt in at boot |
| MAC | Randomize by default (Wi-Fi/Ethernet); override via signed boot option | Reduce passive tracking; allow stable-MAC workflows when needed |
| Network fabrication | Per-session netns + nftables, fail-closed; direct host path remains available | Prevents provider/Tor failures from falling back to host egress |
| Initial providers | Proton, RiseupVPN, Tor, Cloudflare WARP | Requested initial set; additional providers added later |
| Provider limits | Not enforced by the OS/AI | Provider plan, P2P, and server-count rules belong to provider infrastructure |
| Tor scope | Available to all apps, not only AI agents | User needs privacy egress for browsers, CLI, and arbitrary apps |
| Tor/VPN layering | Both `tor+vpn` (Tor-over-VPN) and `vpn+tor` (VPN-over-Tor) profiles | Requested both directions; VPN-over-Tor uses TCP-capable transport and fails closed when unsupported |
| DNS policy | Never automatic ISP/DHCP DNS; default Quad9 DoH/DoT; all resolvers selectable | Privacy by default; ISP DNS only via explicit manual UI/text choice; fail closed on resolver failure |
| GUI control | GUI-first control center, tray, and right-click context menus; TUI/CLI fallback is complete | User requires every operation through GUI/context menus with TUI fallback |
| Window modes | Free (default, KDE-like floating/snapping), Floating, Tiled, WM-specific layouts | User requires multiple modes with Free as default; switchable via tray/context menu/hotkeys |
| Chooser and wallpapers | HTML + CSV/XLSX application chooser with custom name/link fields; shared `assets/wallpapers/` with auto/manual cycling | User needs category selection and wallpapers picked up by every desktop/WM |
| Remote desktop | Remmina/FreeRDP, RustDesk, TigerVNC, wayvnc; no auto-start servers | Stable/widely used remote protocol tooling; explicit user enablement |
| File sharing | Integrated `ai-share` + context menus: LocalSend/KDE Connect/PairDrop over Wi-Fi/LAN, BlueZ/Blueman/OBEX over Bluetooth, MTP/libimobiledevice/USB | Effortless transfer to Android, iPhone, and other devices; iPhone BT limits documented |
| TUI defaults | Vim default editor; Yazi default file-manager candidate; glow/mdcat/bat, pdftotext+less, chafa/viu, w3m readers | User requested best TUI tools with Vim as default; alternatives selectable |
| Docs and images | LibreOffice, Okular, Zathura, Evince, Calibre, Pandoc, Poppler, Tesseract, ImageMagick; lightweight all-format image viewer candidates qimgv/nomacs/imv/nsxiv | Broad document handling/conversion and lightweight scrollable image viewing |
| Communication | Telegram, Discord, Element + Matrix clients (Fractal/Nheko/SchildiChat/Cinny/Gomuks), Signal, WeeChat; Mattermost in chooser; no irssi | Requested communication set; TUI IRC remains WeeChat |
| Coding editors | VSCodium and VS Code side by side where possible, Cursor, Zed, JetBrains Toolbox, Android Studio, Neovim/Helix/Emacs; AI plugins use vault/egress | User requested widely used editors with AI integration; VSCodium/VS Code both listed |
| VMs and compat | QEMU/KVM/libvirt/virt-manager; Windows/Linux/Android/Hackintosh guests on internal/external/pendrive storage; Wine/Proton/Bottles/Lutris | User requires portable VMs with kernel/lib support and Windows app compatibility |
| Development | C/C++, Rust, JS/TS, Python, Java, Kotlin, PHP, HTML/CSS, SQL/databases, Android SDK/NDK/emulator, Linux/BSD/Qubes/Debian/Gentoo build tooling, Apple cross-platform notes | Portable workstation plus distro/VM development scope |
| VPN/Tor content policy | OS does not filter based on political/legal/content or provider limits | Tool is neutral; provider/network authority stays authoritative |
| AI harnesses | Pi + OpenCode only initially; future harnesses addable after boot | Reduces unsupported surface in initial image |
| AI config | Canonical universal rules/config shared by harnesses; POSIX + bash/zsh/fish compatible | Avoid per-harness drift |
| Shell | fish default using current profile; bash fallback and rescue shell | User preference; bash remains guaranteed bootstrap path |
| Desktops | Xfce (default/no-GPU), KDE Plasma Wayland, Sway, Hyprland; consistent menu/theme/tray and color | Xfce works without GPU acceleration; alternatives supported with research-backed final selection |
| Browsers | Google Chrome, Chromium, ungoogled-chromium, Brave, Tor Browser | Requested initial set; per-egress isolated `--user-data-dir` |
| Storage | All internal partitions and user-mounted extra drives accessible to desktop/CLI/apps/agents | Universal storage requirement; no app sandbox blocking access |
| Extra storage | Devices visible in file manager, never auto-mounted; click mounts read-write, right-click offers read-only | Workspace Rule 24 and user safety; user click is explicit per-instance consent |
| Boot minimalism | Only essential boot/display/network/auth services; Tailscale installed but disabled; optional services start on user action | Predictable, quiet, smaller attack surface |
| Development | C/C++, Rust, JS/TS, Python, Java, Kotlin, PHP, HTML/CSS, SQL/databases, Android SDK/NDK/emulator, Apple cross-platform notes | Portable workstation scope |
| Optional repositories | `ai-repo` profiles with official upstream trust roots; official Debian `trixie-backports` enabled by default (Hyprland + `libhypr*`, `desktop-hyprland` builds with `--backports true`); builtin kernel `checkpatch.pl` extracted from Debian `linux-source` (disabled unless selected/linux-source present); Qubes OS 4.3 Debian trixie domU repo (official key fingerprint verified), Google Android cmdline-tools (pinned URL + SHA-1 from Google XML), Fedora 44 `mock` container, and Gentoo stage3 Catalyst container disabled by default with explicit confirmation | Official sources avoid untrusted third-party repos/keys; `NotAutomatic` backports keep normal upgrades stable; high-risk trust/container/proprietary/license impacts require informed consent; repo enable only configures access, never installs packages; build-only snapshot backports are stripped at runtime |
| Software selection | Browser-openable `config/chooser/software-groups.html` generated from `software-catalog.json` (groups > categories > checkbox options with packages/repos/defaults); Save generates `config/software-selection.json`; `resolve-selection.py` converts it to the live-build package list/repo selection; core + hardware layer always included; legacy profiles used when selection file absent | Pre-ISO customization without editing package lists by hand; reproducible validation of option/package ids; user selects only desired optional software; HTML works offline with file picker/download fallback |
| Kernel/hardware validation | `required-config.txt` manifest + build hook validates `/boot/config-*`; `MODULES=most` + live-boot hook; shared `hardware-support` layer adds full firmware/microcode/cryptsetup-initramfs/ntfs/exfat/VPN/perl/installer/Podman stack to every profile including core | Stock Debian kernel already provides required modules; explicit build-time manifest check catches regressions; profile-independent hardware/container prerequisites remove core/browser/hyprland gaps; no custom kernel compile needed |
| USB system modes | Live USB (squashfs + optional LUKS2/Btrfs persistence) plus Debian live-installer (`--debian-installer live`, `debian-installer-launcher`, `ai-stick install-usb`, desktop entry) to install the same configuration as an updateable writable full Debian system on a separate target USB/disk; bounded journald/logrotate/tmpfiles/`ai-storage` rules in all modes | One ISO supports live privacy/portability and normal installed-system apt updates; installer handles bootloader/fstab; bounded logs prevent agent/container workloads filling USB; target selection is manual/destructive-consent |
| Vault | Encrypted vault via `ai-vault` credential helper; no secrets in ISO, logs, or process args | Key isolation while keeping uniform harness config |
| Tray parity | SNI appindicator + fallback tray behavior for all desktops | Consistent status/controls across desktops |
| Repository/release | Public GitHub repository; standard hosted CI for unsigned component builds/assembly; local-only signing; direct artifact when <=1.9 GiB, otherwise `<1.9 GiB` chunks, to GitHub Releases and encrypted `gdrive-crypt:ai-pendrive/` mirror | Free public CI minutes; no private keys in hosted CI; direct publishing avoids unnecessary splitting while chunking still handles GitHub asset limits; encrypted remote needs no extra encryption layer |
| Image fetch | Streaming verified download from GitHub or gdrive-crypt into final destination; metadata signature checked before assets/chunks | Avoid staging full artifacts locally; verify each asset/chunk and whole-image hash; supports external-volume destination |

### 2.2 Rejected Alternatives

- **System-enforced provider quotas/content blocking** — rejected because the OS
  must not enforce provider plan limits or paternalistic content policy.
- **Host-wide VPN client as the only egress** — rejected because it prevents
  keeping host traffic direct and breaks per-session isolation.
- **Tor only inside Pi** — rejected because all apps need privacy egress.
- **Unencrypted persistence or plain LUKS without authenticated integrity** —
  rejected because persistence must resist tampering, not just disclosure.
- **Unsigned kernel command-line overrides for IPv6/MAC** — rejected because a
  tampered boot menu could bypass security defaults.
- **Secure-Boot-only hardware policy** — rejected; image must still boot with
  Secure Boot disabled while clearly reporting reduced assurance.
- **Separate AI config trees per harness** — rejected in favor of one canonical
  config applicable to Pi, OpenCode, and future harnesses.
- **Auto-mounting external/internal drives** — rejected by Rule 24 and device
  ownership; devices must appear unmounted, with click RW mount and right-click
  read-only mount by explicit user action.
- **Automatic ISP/DHCP DNS fallback** — rejected; any profile must never use ISP
  DNS implicitly, only explicit per-profile selection through UI/text config.
- **WireGuard-over-Tor without transport warning** — rejected; WireGuard UDP
  cannot directly traverse Tor, so VPN-over-Tor must use TCP-capable transport
  or fail closed.
- **TUI-only or GUI-only control** — rejected; GUI/context menus are primary
  with complete TUI/CLI fallback to satisfy both accessibility and automation.
- **Forced tiling or single window mode** — rejected; Free (KDE-like floating/
  snapping) is default, with Floating/Tiled/WM-specific modes selectable.
- **Bundling proprietary OS images** — rejected; Windows, macOS/Hackintosh, and
  Android guest images are user-supplied; running Hackintosh is subject to
  Apple licensing and compatible hardware.
- **Optional harnesses/VPN clients preloaded (Claude Code, Codex, Copilot,
  Gemini CLI, OpenCode Zen, Windscribe, hide.me, PrivadoVPN)** — deferred; the
  user may install them after boot from inside the OS.
- **Single desktop lock-in** — rejected; four desktop profiles are supported,
  with final theme/desktop selection deferred to chooser/research phase.
- **Bundling non-requested development ecosystems in the initial profile** —
  out of initial scope; can be added later without architecture change.
- **Third-party or repackaged repositories for Hyprland, Qubes, mock, Catalyst,
  or Android SDK** — rejected in favor of official upstream sources: Debian
  `trixie-backports`, Qubes OS official `deb.qubes-os.org/r4.3/vm` with its
  official signing key, Google `dl.google.com` cmdline-tools with Google XML
  SHA-1, official digest-pinned Fedora 44 image for `mock`, official Gentoo
  `stage3` image for Catalyst, and Debian `linux-source` for `checkpatch.pl`.
- **Silent high-risk repo enablement, default Qubes/Android/sdk packages, or
  automatic large downloads/container builds** — rejected; high/medium-risk
  profiles require confirmation, repo enabling only adds source/state, no Qubes
  dom0 packages are offered, and SDK/container tooling is fetched/built only on
  explicit user invocation after enabling or explicit selection.
- **Fixed profile package lists only or editing package lists by hand** —
  rejected; software catalog/HTML/pre-build JSON selection lets the user choose
  checkbox options per category and generates the package list reproducibly.
- **Live-only read-only root as the sole USB mode** — rejected for users wanting
  normal updates; Debian live-installer is embedded so the ISO can install the
  same configured system onto a target USB/disk while retaining live mode.
- **Unbounded journals/logs on USB installs** — rejected; journald caps,
  logrotate, tmpfiles cleanup, and `ai-storage prune/check` bound agent logs and
  warn below free-space floor.
- **Custom kernel build toggling options at build time** — rejected for now;
  Debian's signed 6.12 kernel already provides required options and live-boot
  initramfs modules; a manifest+hook verifies them while keeping Secure Boot
  chain compatible with Debian's signed kernel. A custom fragment can be added
  later if a missing option is discovered.

### 2.3 Constraints and Honest Limits

- Secure Boot + signed boot artifacts + dm-verity + authenticated LUKS protect
  software/persistence as far as firmware/hardware permit; they cannot prove the
  physical firmware, USB controller, or hardware are untampered.
- Recovery of keys or data from a damaged/unknown encrypted disk depends on
  user-escrowed recovery material; TPM binding is supplementary, not sole recovery.
- Apple platform builds/notarization require macOS/Xcode or a Mac host; the
  pendrive provides notes/cross-build support only.
- RiseupVPN namespace containment must be verified in QEMU before release.
- Providers may change plans/endpoints at any time; provider infrastructure, not
  the OS, is authoritative for account eligibility and acceptable use.
- VPN-over-Tor requires a TCP-capable VPN transport/proxy; WireGuard UDP over
  Tor is not possible and must fail closed rather than bypass Tor.
- Tor cannot carry UDP; UDP apps inside Tor profiles fail closed unless they
  can use a TCP-based transport.
- Hackintosh/macOS guests depend on compatible hardware, KVM support, and Apple
  licensing; no Apple OS media is supplied. Windows and Android guest images
  are also user-supplied, and GPU passthrough depends on IOMMU/hardware support.
- Mobile file-sharing capabilities vary by peer OS: iPhone Bluetooth file
  transfer is not equivalent to Android OBEX; LocalSend/PairDrop/USB
  libimobiledevice paths are documented for iPhone use.
- Lightweight image viewers may rely on ImageMagick/codec plugins for exotic
  formats; some RAW/HEIF/JXL features vary by hardware/decode path.
- Optional repositories add upstream trust and supply-chain assumptions that
  the image does not control: Debian backports may carry newer kernels/libraries
  when explicitly installed; Qubes packages are domU/template software and must
  not be installed in the live image or as dom0; Google Android SDK components
  are proprietary (license acceptance required), large, and use SHA-1 checksums
  from Google's HTTPS XML; Fedora mock and Gentoo Catalyst run root-like builds
  inside containers sharing the host kernel and are not suitable for untrusted
  inputs without VM isolation.
- Installed-to-USB mode uses Debian live-installer; installing requires a
  separate target USB/disk (cannot target the running live medium), target
  selection is manual/destructive, and Secure Boot/MOK enrollment for the
  installed system is not yet automated. Live mode remains read-only squashfs
  with persistence; normal apt updates apply in installed mode.
- Full firmware/microcode and container tools enlarge the base image; kernel
  option verification relies on Debian's signed kernel config path
  (`/boot/config-*`) and does not compile a custom kernel. `google-android`
  selection downloads proprietary cmdline-tools at build time and still requires
  license acceptance at runtime; mock/Catalyst container builds are still
  unvalidated end-to-end until cloud/KVM smoke runs.
- No physical hardware test is run automatically; it requires explicit user
  instruction and an attached USB device.

### 2.4 Open Decisions and Deferred Items

1. **Desktop/WM and theme final selection** — all four desktop options are
   supported; final default selection(s), WM mode helper mapping, and theme are
   deferred to the research/chooser phase.
2. **Secure Boot key/MOK enrollment UX** — exact wording and firmware-specific
   enrollment flow is deferred.
3. **RiseupVPN netns validation** — requires QEMU test before shipping.
4. **Fish profile** — current profile selected; suggested improvements are
   conditional Node heap sizing and vault-aware key loader. No clearly better
   alternate profile was found in the current environment.
5. **Android Emulator acceleration** — KVM is required for practical speed;
   fallback is slow software rendering or a physical Android device over USB.
6. **Additional providers/harnesses** — installable later from the booted
   pendrive; not in initial bundle.
7. **Project git boundary** — resolved: standalone repository rooted at the
   project directory, branch `main`, public GitHub remote configured as
   `origin`; commit per logical change and never commit secrets, keys, runtime
   logs, `tmp/`, or build artifacts. Public docs/code must not contain personal
   usernames, host-specific absolute paths, or private workspace paths.

8. **Chooser defaults** — exact default image viewer (qimgv vs nomacs), TUI file
   manager (Yazi vs ranger), and final desktop/theme pair are selected through
   the chooser/research phase; both VSCodium and VS Code are intended side by side.
9. **VPN-over-Tor validation** — adapter/transport feasibility must be verified
   in QEMU (OpenVPN TCP or reviewed TCP proxy/tunnel); unsupported providers fail
   closed.
10. **VM/Hackintosh validation** — Windows/Linux/Android guests and storage
    placement need QEMU/virt validation; Hackintosh requires hardware/licensing
    review and is not supplied with Apple media.

## 3. Upstream Conformance Rules

### 3.1 Supported Target Matrix (Linux Rule 6)

| Field | Supported / Target |
|---|---|
| Build host | Debian 13 (trixie), `amd64`, isolated build VM/container |
| Image target | `amd64`, x86_64 UEFI (primary) and BIOS (compatibility), systemd |
| Secure Boot | UEFI Secure Boot enabled (signed chain) and disabled modes |
| Filesystem | Btrfs on LUKS2 authenticated encrypted partition |
| Init/network | systemd, NetworkManager, nftables, WireGuard kernel/userspace |
| Containers | Podman/container runtime where available; Android emulator virtualization |
| Unsupported | Non-Debian build hosts, `arm64` target (requires spec update), macOS-native image builds |
| Hardware class | x86_64 with optional GPU; Xfce default profile works without GPU acceleration |

### 3.2 Extracted Upstream Rules

- **Debian live-build:** image assembled from package lists and includes; clean
  chroot configuration; reproducible inputs pinned to a Debian snapshot; build
  does not modify the host.
- **UEFI Secure Boot / shim / MOK:** Microsoft-signed shim or user-enrolled MOK
  validates the project cert; kernel/initrd/GRUB config must be signed; unsigned
  kernel command-line edits must not silently weaken Secure Boot enforcement.
- **dm-verity:** read-only root hash must be sealed by signed boot metadata;
  data changes on root partition fail verification; writable layer is separate.
- **LUKS2 + Btrfs:** argon2id KDF; authenticated integrity; mount subvolumes
  explicitly; recovery passphrase and backup header supported.
- **systemd units:** use explicit dependencies, no auto-start for optional
  services; sandbox hardening (`NoNewPrivileges`, `PrivateTmp`, least privilege).
- **NetworkManager:** randomized MAC default per connection, stable override
  only via signed boot option; no connectivity fallback leak.
- **nftables/netns:** default-deny inside egress namespaces; allow only chosen
  interface and protocol; IPv6 blocked by default unless boot override enabled;
  DNS handled per egress with leak prevention; ISP/DHCP DNS never auto-used.
- **DNS (systemd-resolved/DoH/DoT):** explicit per-profile resolver
  configuration; default Quad9 DoH/DoT; resolver failure fails closed; no DHCP
  or IPv6 RDNSS DNS fallback; Tor uses remote DNS (`socks5h`) or DNSPort; all
  choices available through GUI and text config.
- **VPN-over-Tor:** use TCP-capable VPN transport/proxy only; WireGuard UDP
  through Tor unsupported and must fail closed; Tor-over-VPN remains separate.
- **WireGuard:** keys generated locally; private keys never shipped; `wg-quick`
  not used directly for untrusted configs; namespace-scoped interfaces.
- **Tor:** TCP-only proxy/SOCKS handling; UDP rejected/fail-closed; official
  Tor Browser signature and update process respected.
- **Proton/WARP/Riseup:** official client/config sources only; non-official
  binaries not bundled; `wgcf` source reviewed/pinned if used for WARP config;
  provider plan/ToS limits remain provider-enforced, not OS-enforced.
- **Tailscale:** installed package, service disabled at boot; user starts/enables
  explicitly; no pre-auth key embedded in image.
- **Browsers:** Debian Chromium/ungoogled source rules respected; Google Chrome
  and Brave installed from official repositories/subscription policies; Tor
  Browser extracted from signed official release; browser sandbox not disabled
  by default.
- **udisks2/GVFS/file managers:** enumerate devices as unmounted; no automount
  rules; primary action mounts read-write only on user click; context menu
  offers read-only mount; encrypted devices prompt; mount failure surfaces UI
  error; all mounts remain user-initiated.
- **Desktop/WM:** stable, widely used profiles with consistent XDG menus,
  StatusNotifier/AppIndicator, context menus, modes, wallpaper integration,
  and no forced tiling; final selection uses upstream/GitHub/Reddit research.
- **File sharing:** LocalSend/KDE Connect/PairDrop for Wi-Fi/LAN, BlueZ/Blueman/
  OBEX for Bluetooth, MTP/gvfs-mtp and libimobiledevice/ifuse for Android/iPhone
  inventory, and croc/qrcp/magic-wormhole as TUI fallbacks; sharing servers
  start on user action only.
- **VMs/compat:** QEMU/KVM/libvirt/virt-manager with OVMF, swtpm, virtio and
  optional VFIO; VM disks may live on pendrive/external storage only when
  mounted; Wine/Proton/Bottles/Lutris use official sources and per-prefix
  isolation; no proprietary OS media bundled.
- **Remote desktop:** Remmina/FreeRDP, RustDesk, TigerVNC/wayvnc installed;
  server daemons disabled by default and enabled only by explicit user action.
- **Applications/chooser:** chooser HTML and CSV/XLSX use plain selectable
  entries with custom name/link boxes; wallpaper folder shared across all
  profiles; no telemetry, no automatic app installation without user action;
  Vim default TUI editor; no irssi (WeeChat only).
- **Android SDK/NDK:** SDK licenses accepted by the user in build/runtime where
  required; emulator acceleration checked at runtime; Android builds use
  isolated workspace directories.
- **Secrets:** age-encrypted vault; keys/passphrases never in Git, ISO, build
  logs, shell history, or world-readable runtime files.

## 4. Project Structure Charter

Current scaffold layout (empty placeholders are marked `.gitkeep`):

```text
distros/ai-pendrive/
├── ARCHITECTURE.md / .html          # design details, data flow, component logic
├── SPECIFICATION.md / .html         # this document: requirements, rules, gates
├── HANDBOOK.md / .html              # eventual user/developer guide
├── TOOLS-AND-APPLICATIONS.md / .html # full planned GUI/TUI app and tool catalog
├── PROJECT_CONTEXT.md / .html       # state snapshot
├── ROADMAP.md / .html               # phases and acceptance gates
├── logs/                            # project ledgers and runtime log subdirs
├── auto/                            # live-build auto scripts
├── config/                          # package lists, includes, hooks, scripts
│   └── chooser/                     # applications.{html,csv,xlsx} + software-catalog.json/software-groups.html
│   ├── software-selection.json      # pre-build selected option ids (processed by resolve-selection.py)
│   └── includes.chroot/             # /etc defaults, systemd units, ai-* helpers, kernel manifest,
│                                    # hardware/log/storage configs, ai-storage/ai-stick/ai-repo
│       ├── usr/share/ai-pendrive/repos/ # optional repo .conf/README/Containerfiles
│       └── usr/share/keyrings/ai-qubes-os.gpg # official Qubes 4.3 key (disabled profile)
├── runtime/                         # target layout scaffold; current helpers in config/includes.chroot/usr/local/bin
├── providers/                       # direct, airgap, proton, riseup, warp, tor, tailscale
├── profiles/                        # core, dev, android, browser, ai, desktop-* + shared/{virtualization,live-build-tooling,android-dev}
├── assets/                          # boot/desktop/app assets
│   └── wallpapers/                  # shared wallpapers for all desktops/WMs
├── scripts/                         # build/sign/fetch/keys/CI helpers + chooser generators (<= 150 lines each)
├── config/signing/                  # public MOK cert, release public key, key manifest
├── secrets/                         # gitignored local private keys/credentials
├── testbed/                         # QEMU/leak/integration test definitions
└── docs/research/                   # researched upstream notes and findings
```

- **Git boundary:** standalone repository rooted at this project directory
  (`.git`, branch `main`, public GitHub remote `<owner>/ai-pendrive`);
  parent the parent workspace repository remains workspace-level; no cross-project
  imports, symlinks, or file reuse (Rule 21).
- **Doc boundary:** one topic lives in one document; other docs cross-reference.
- **Logs layout:** ledgers in `logs/`; runtime/ignored logs in `logs/build`,
  `logs/output`, `logs/error`, `logs/run` (Rule 22f).
- **Naming:** user-facing runtime commands use `ai-*`; profiles are lowercase
  kebab-case; provider ids are lowercase; systemd units use `ai-*.service`.

## 5. Build and Packaging Specification

- Build only inside an isolated Debian 13 VM/container with explicit user
  approval for any build execution; never on the host directly.
- Build environment definition lives in `build-env/`: `Containerfile` pins the
  Debian 13 base image digest and build tooling, and `SNAPSHOT` pins the Debian
  snapshot timestamp (`20261227T000000Z` initially). `scripts/build/run-in-build-env.sh`
  is the shared local/CI entrypoint; `config/apt/apt.conf` disables expired
  Release checks for pinned snapshots.
- Use Debian snapshot pinning, recorded package versions, and generated SBOM.
- Build/release interface and user steps live in `HANDBOOK.md`; Phase 1
  integrity/signing/partitioning helpers exist (`make-verity.sh`,
  `make-uki.sh`, `sign-boot.sh`, `make-persistence.sh`, `partition-usb.sh`, wired
  through `assemble-iso.sh` and `write-usb.sh`). Assembly builds per-profile
  signed UKIs for the shim/GRUB/UEFI chain and requires `systemd-ukify` +
  `systemd-boot-efi`; later roadmap phases cover runtime full-interface parity
  and physical hardware validation.
- Release pipeline: public GitHub Actions build unsigned components and assemble
  chunks on hosted runners; signing is local-only; signed chunks plus
  `manifest.json`, `SHA256SUMS`, and `SHA256SUMS.sig` are published to GitHub
  Releases and mirrored to already-encrypted `gdrive-crypt:ai-pendrive/images/`.
- Release chunks are `<1.9 GiB`; streaming fetch verifies metadata, chunks, and
  final artifact directly into a destination path. Planned SBOM/build-manifest
  artifacts remain under deferred Phase 1/6 implementation.
- Signing keys stay local in gitignored `secrets/`, backed up to
  `gdrive-crypt:ai-pendrive/credentials/` without extra encryption; public MOK
  cert/release key live in `config/signing/`. Private keys never enter hosted CI,
  the image, repository, or logs.
- Hosted QEMU smoke testing (`.github/workflows/qemu-smoke.yml`) is read-only,
  downloads and verifies the signed release, runs `testbed/run-qemu-smoke.py` in
  direct/UEFI/all modes on `ubuntu-24.04`, requires accessible `/dev/kvm` for
  acceptance runs, and uploads screenshots/OCR/log artifacts; hosted CI never
  receives signing keys or mutates releases. Local runs may still use TCG.
- Profiles select package lists/assets layered on the `core` image; browser,
  AI, dev, Android, and desktop layers are independent optional profiles. Every
  non-core profile appends `profiles/shared/virtualization.list.chroot`; `dev`,
  `android`, and `desktop-*` profiles also append
  `profiles/shared/live-build-tooling.list.chroot` and
  `profiles/shared/android-dev.list.chroot` in `scripts/build/build-rootfs.sh`.
- Package lists are maintained under `config/package-lists/` and
  `profiles/*/packages.list.chroot` + `profiles/shared/`; desktop assets,
  systemd units, sudoers, policy files, and runtime `ai-*` scripts under
  `config/includes.chroot/`. `desktop-hyprland` additionally passes
  `--backports true` to `lb config` so Hyprland and matching `libhypr*` resolve
  from the pinned snapshot's official `trixie-backports`; the build hook strips
  build-only `-backports` entries from `/etc/apt/sources.list` and extracts
  `checkpatch.pl`/`spelling.txt`/`const_structs.checkpatch` from
  `linux-source`. Optional repo profiles/README/Containerfiles live under
  `config/includes.chroot/usr/share/ai-pendrive/repos/` and are managed by
  `ai-repo` (`config/includes.chroot/usr/local/bin/ai-repo`,
  `usr/lib/ai-pendrive/repo-common.sh`). Offline tests validate Phase 1
  helpers, UKI/verity assembly, runtime helpers, repository tools
  (`testbed/test-repo-tools.sh`), and software selection/kernel checks
  (`testbed/test-selection-and-kernel.sh`).
- **Software selection and hardware layer:** every profile appends
  `profiles/shared/hardware-support.list.chroot` (firmware, microcode,
  cryptsetup-initramfs, NTFS/exFAT/FUSE/LVM/mdadm, WireGuard/OpenVPN, perl,
  debian-installer-launcher, Podman stack). If `config/software-selection.json`
  exists (or `AI_SOFTWARE_SELECTION` points to one), non-core profiles resolve
  it via `scripts/build/resolve-selection.py` from
  `config/chooser/software-catalog.json`; otherwise legacy profile/shared lists
  apply. `config/chooser/software-groups.html` is generated by
  `scripts/generate-software-chooser.py` and saves the JSON offline.
- **Kernel/initramfs verification and installed USB:** hook
  `0200-ai-kernel-check.hook.chroot` validates `/boot/config-*` against
  `config/includes.chroot/usr/share/ai-pendrive/kernel/required-config.txt`;
  `90-ai-live.conf` sets `MODULES=most`; `build-rootfs.sh` uses
  `--debian-installer live` and `debian-installer-launcher`/`ai-stick
  install-usb`/desktop launcher provide install-to-USB. Journald/logrotate/
  tmpfiles limits and `ai-storage` ship in all profiles/installed systems.
- **Hosted workflow dispatch:** `build-core.yml`, `build-profiles.yml`,
  `assemble-release.yml`, and `qemu-smoke.yml` accept both
  `workflow_dispatch`/tag and `repository_dispatch` (`build-core`,
  `build-profiles`, `assemble-release`, `qemu-smoke`) with `version`/`profile`
  payloads, allowing the available token to trigger cloud builds and KVM smoke
  when `actions=write` is unavailable.
- Rootfs image is read-only + dm-verity; persistence is the LUKS2/Btrfs partition;
  ISO build is reproducible where tooling permits, with hashes recorded.

## 6. Code Standards

- Source code files: max 150 lines, single responsibility (Rule 13).
- Shell: POSIX-friendly bash for boot/build/bootstrap, `set -euo pipefail`,
  quoted expansions, no destructive assumed paths; validate with `bash -n` and
  `shellcheck`.
- Python: standard library where practical, `ruff`/`py_compile` clean; small
  modules.
- JS/TS: lint/typecheck before use; no embedded secrets.
- ASCII-only source and comments; no hardcoded secrets, provider credentials, or
  personal keys.
- Prefer structured config (JSON/TOML/YAML) with validators; desktop entries and
  systemd units syntax-checked.
- Runtime user commands are small `ai-*` frontends with clear `--help`, exit
  codes, and `--dry-run` where destructive.
- No auto-mount, no automatic wipe, no background traffic without user action.
- GUI/context-menu actions and TUI/CLI fallbacks must expose the same operation
  semantics; GUI must never be a second-class subset.
- DNS code must never consume DHCP/NetworkManager-provided resolver addresses
  unless the user has explicitly selected the labelled ISP DNS option.

## 7. Quality Gates

Every modification must pass the workspace pre-commit checklist:

- [ ] Syntax validators pass for every touched file (`bash -n`, `shellcheck`,
  `python -m py_compile`, JSON/XML/YAML parsers).
- [ ] Logic review: edge cases, quoting, permissions, exit codes, fail-closed
  network behavior.
- [ ] No secrets/private keys/tokens in files, logs, or ISO artifacts.
- [ ] GUI/context-menu and TUI parity verified for new/changed operations.
- [ ] DNS leak/no-ISP-DNS policy, fail-closed behavior, and no-auto-mount policy
  preserved by unit/integration checks where applicable.
- [ ] Application catalog and chooser entries match new tools; shared wallpaper
  folder remains desktop/WM-agnostic.
- [ ] Source files <= 150 lines; docs exempt.
- [ ] New/modified Markdown carries AI disclaimer and HTML pointer; regenerate
  HTML via the workspace docs generator script and run pointer/selector
  and equality checks.
- [ ] Project and domain logs updated immediately (Rules 3, 9, 10, 23).
- [ ] `SPECIFICATION.md` consulted before/after change; new lessons recorded.
- [ ] Offline tests pass (`test-phase1-helpers.sh`, `test-assemble-iso.sh`,
  `test-runtime-helpers.sh`, `test-qemu-checks.py`, `test-repo-tools.sh`,
  `test-selection-and-kernel.sh`) and workflow YAML parses when touched.
- [ ] Cross-doc consistency check (links, file paths, commands, profile names).
- [ ] Runtime/security acceptance gates in `ROADMAP.md` Phase 6 must pass before
  release.

## 8. Lessons Learned Registry

- **LL-001 — Provider limits are the provider's responsibility.** The OS and AI
  must not enforce Proton Free server/P2P/count limits or similar provider plan
  rules; provider infrastructure remains authoritative.
- **LL-002 — Security defaults need signed boot overrides.** IPv6 deny-default
  and MAC randomization remain tamper-resistant only if overrides are part of
  the signed boot configuration (not unsigned kernel args).
- **LL-003 — Browser profile isolation requires distinct `--user-data-dir`.**
  Chromium `--profile-directory` shares the process/cache; per-egress isolation
  needs separate data directories and explicit proxy binding.
- **LL-004 — Tor must be universal and fail closed.** Tor egress belongs in a
  shared netns/proxy layer usable by every app, with UDP rejected rather than
  silently leaking outside Tor.
- **LL-005 — Fish must never become a bootstrap dependency.** Keep bash fallback
  and rescue shell fully functional; fish is the interactive default only.
- **LL-006 — Secure Boot has honest limits.** It verifies signed boot artifacts;
  it cannot attest hardware/firmware. Authenticated LUKS protects persistence
  integrity; state limitations clearly in UI/docs.
- **LL-007 — RiseupVPN netns containment is unverified.** Do not ship fallback
  to host egress; validate official client/helper behavior in QEMU first.
- **LL-008 — Never auto-mount storage.** Extra drives remain user-mounted; device
  consent (Rule 24) must be respected by all runtime commands.
- **LL-009 — Current fish profile needs two small hardening changes.** Suggested
  conditional `NODE_OPTIONS` heap size and vault-aware provider key loading;
  plaintext key fallback must not be default.
- **LL-010 — One canonical AI configuration.** Pi, OpenCode, and future harnesses
  should consume the same rules/config; per-harness duplicate files drift.
- **LL-011 — Never consume ISP/DHCP DNS implicitly.** NetworkManager/DHCP
  resolver leases are not a permitted default under any profile; use explicit
  per-profile resolver config, default Quad9 DoH/DoT, and fail closed when the
  chosen resolver is unavailable.
- **LL-012 — VPN-over-Tor needs TCP transport.** WireGuard UDP cannot traverse
  Tor; only TCP-capable VPN transports/proxies can run over Tor and must fail
  closed otherwise. Keep Tor-over-VPN and VPN-over-Tor as distinct profiles.
- **LL-013 — GUI parity is a requirement, not decoration.** Every operation
  needs a GUI/context-menu path (control center, tray, file manager) plus a
  complete TUI/CLI fallback so actions are never locked to one frontend.
- **LL-014 — Devices visible but never auto-mounted.** File managers enumerate
  unmounted storage; a primary click is RW mount consent and right-click offers
  read-only mount. Do not hide devices or mount them on hotplug.
- **LL-015 — Sharing must be cross-platform and honest.** Use LocalSend/KDE
  Connect/PairDrop for Wi-Fi/LAN, BlueZ/Blueman/OBEX for Bluetooth, MTP/
  libimobiledevice for USB, and document iPhone/iOS Bluetooth limits instead of
  promising unsupported transfers.
- **LL-016 — VM storage is user-mounted.** VM disks on external/pendrive storage
  start only when that storage is already mounted; never auto-mount or silently
  relocate VM disks. Windows/Linux/Android run via QEMU/KVM; Hackintosh requires
  compatible hardware, user-supplied media, and Apple licensing compliance.
- **LL-017 — Windows compatibility layers need managed prefixes.** Wine/Proton/
  Bottles/Lutris are available, with per-prefix isolation and GPU passthrough
  VMs documented as the stronger isolation path for untrusted Windows apps.
- **LL-018 — One catalog and chooser for applications.** `TOOLS-AND-APPLICATIONS.md`
  and `config/chooser/` must stay in sync; Vim remains the default TUI editor,
  Yazi is the default TUI file-manager candidate, WeeChat replaces irssi, and
  both VSCodium and VS Code are listed side by side.
- **LL-019 — Shared wallpapers and window modes are cross-desktop contracts.**
  `assets/wallpapers/` is consumed by all desktop/WM profiles, cycle controls
  are available via menu/tray/hotkey/TUI, and Free (KDE-like floating/snapping)
  is the default mode with Floating/Tiled/WM layouts selectable.
- **LL-020 — Chunking solves asset limits, not runner disk limits.** Standard
  public hosted runners still have ~14 GB disk and 6-hour jobs; split component
  builds and use local/external-disk or self-hosted assembly for very large
  images. Sign only locally; never give private keys to hosted CI.
- **LL-021 — Public repository hygiene is a release gate.** Before making a
  repository public, scrub usernames, host-specific absolute paths, private
  workspace paths, and commit-author metadata; audit current files and full
  history. `gdrive-crypt` is already encrypted, so backups/mirrors need no
  second encryption layer, and it has no compute for assembly.
- **LL-022 — Stream final images, do not stage chunks.** Chunk streaming with
  per-chunk and whole-image hash verification plus signed metadata avoids
  doubling local storage and writes a verified ISO directly to the destination.
- **LL-024 — Direct publish when the artifact fits; split only above the asset
  limit.** `split-artifact.sh` uses `AI_PENDRIVE_CHUNK_MIB` (default 1900 MiB)
  as the threshold: direct releases get one ISO asset and a one-entry manifest
  chunk list; larger artifacts get `.part.NNN` chunks. Upload/asset selection
  must read manifest chunk names rather than glob `*.part.*`, and verification
  must work identically for both delivery modes.
- **LL-023 — Hosted assembly needs explicit tools, draft-aware API handling, and
  ISO9660-safe labels.** `ubuntu-24.04` lacks `xorriso`; install assembly
  packages explicitly in workflows. Draft releases are invisible to the
  `/releases/tags/<tag>` endpoint (list `/releases` instead), and binary asset
  downloads must send `Accept: application/octet-stream` without an earlier
  JSON Accept header. Keep ISO/Joliet volume IDs <=16 `[A-Z0-9_]` characters to
  avoid xorriso warnings.
- **LL-025 — Hosted QEMU smoke needs firmware discovery, OCR, and honest
  acceleration.** Ubuntu ships OVMF under `/usr/share/OVMF/OVMF_CODE_4M.fd` while
  Fedora uses edk2 paths; discover matching code/vars pairs, use `-cpu host` only
  with KVM and `-cpu max` for TCG, and OCR upscaled UEFI screenshots to assert
  boot text rather than nonblank pixels. Hosted acceptance smoke requires
  accessible `/dev/kvm` and fails clearly when unavailable instead of silently
  downgrading to slow TCG. Hosted smoke complements, but cannot replace,
  physical hardware certification.
- **LL-026 — UEFI smoke must enter the boot menu and wait for asynchronous
  screendumps.** OVMF GRUB pauses at the Debian live menu indefinitely unless a
  boot key (`sendkey ret`) is sent; `screendump` returns from the QEMU monitor
  before the PPM file is complete, so poll for a readable file before PNG
  conversion. OCR markers must exclude text present in the boot menu (`debian`,
  `trixie`, `live-boot`) or a hung menu produces a false pass; require live
  system evidence such as `login:`, `linux version`, or `systemd`.
- **LL-027 — dm-verity and persistence helpers must follow live-boot and
  consent contracts.** live-boot expects `filesystem.squashfs.verity`,
  `filesystem.squashfs.roothash` (bare hex, no trailing newline), and
  `filesystem.squashfs.roothash.p7s`; only signed local builds may enforce
  `dm-verity-enforce-roothash-signature`. Persistence formatting requires root
  plus explicit `--yes-destroy-target` (or runtime `ai-persistence --yes-destroy`)
  on an unambiguous partition or image, never auto-guesses devices, and never
  mounts external media automatically.
- **LL-028 — Runtime helpers must be testable offline and path-injectable.**
  Runtime `ai-*` scripts live under `config/includes.chroot/usr/local/bin`,
  source shared `/usr/lib/ai-pendrive/common.sh`, and accept env overrides
  (`AI_STATE_DIR`, `AI_ETC_DIR`, `AI_CMDLINE_PATH`, `AI_SYS_PREFIX`, `AI_VM_DIR`,
  etc.) so stub tests run without root, real devices, or host `/etc` writes.
  Tests must never write stubs into the source tree (use a temp `bin/` on
  `PATH`). `ai-mount` must parse `lsblk -P` key/value output so unmounted devices
  with empty fields remain visible; no helper mounts external storage without
  explicit user action. Non-core profile layers are shared fragments under
  `profiles/shared/` appended at build time; Debian snapshot package availability
  and missing vendor packages (Android Emulator/NDK, Qubes, Hyprland) must be
  verified against the pinned index rather than assumed.
- **LL-029 — Optional repositories must expose provenance, risk, and explicit
  consent; never silently install or trust.** Each `ai-repo` profile documents
  official source, trust root, risk level, and why chosen; high/medium-risk
  enablement requires interactive `yes` or explicit `--yes` after showing the
  risk detail (GUI shows `ai-repo show` + confirmation first); enabling an apt
  profile writes only a `Signed-By` `.sources` file, and disabling leaves
  installed packages/files untouched. Verify official keys/checksums (Qubes key
  fingerprint `1B496066C096FE93D4CF0A6E720415900AB8C804`; Google cmdline-tools
  SHA-1 from `repository2-3.xml`), keep Qubes domU repo disabled and
  template/builder-only (never dom0 in live), and keep Fedora mock/Gentoo
  Catalyst in official pinned container images built locally on first use (VM
  isolation for untrusted builds). Hyprland uses official Debian
  `trixie-backports` (`--backports true` at image build; `NotAutomatic` is why
  stable upgrades stay stable); checkpatch comes from Debian `linux-source`
  extracted at build time, not a package/repo.
- **LL-030 — Software selection must be explicit, offline, and validated.**
  The browser chooser (`software-groups.html` from `software-catalog.json`)
  writes `config/software-selection.json`; `resolve-selection.py` recomputes
  packages/repositories and fails on unknown options/invalid package names.
  Core + hardware layer always ship; optional packages/repos come only from
  selected options. Legacy profiles remain the fallback when no selection file
  exists. Keep the HTML source embedded from the JSON catalog, not hand-edited.
- **LL-031 — Kernel/hardware coverage is verified, not assumed.** Debian's
  signed 6.12 kernel provides dm/LUKS/verity, filesystem, namespace/cgroup/
  seccomp, KVM/VFIO/IOMMU/virtio/vhost/vsock, Xen, DRM/audio/wireless/BT
  modules; build hook `0200-ai-kernel-check` fails on missing manifest options,
  `MODULES=most` + live-boot hook handle initramfs modules, and
  `hardware-support` layer supplies firmware/microcode/storage/VPN/perl/
  installer/Podman prerequisites on every profile. Repos fail fast when
  Podman/Java/checkpatch prerequisites are absent.
- **LL-032 — One USB image, two explicit modes.** Live mode stays read-only
  squashfs + optional LUKS2/Btrfs persistence; installed full-system mode uses
  Debian live-installer (`--debian-installer live`, launcher/desktop entry) to
  write a normal updateable Debian system to a separate target USB/disk. Never
  install onto the currently booted live medium; `ai-boot-setup` treats a
  non-`boot=live` cmdline as `installed`; persistence autostart runs only in
  live persistent/snapshot modes. Installed/live systems inherit bounded
  journald/logrotate/tmpfiles and `ai-storage` (free-space check + prune).
- **LL-033 — Boot state and destructive target checks are explicit.** Runtime
  helpers invoked from desktop autostart or sudo must load `/run/ai-pendrive/
  boot.env` themselves (snapshot mode depends on it) and resolve
  `/dev/disk/by-label` symlinks before strict partition-path validation.
  `ai-boot-setup` must report Secure Boot/efivar state, signed dm-verity intent,
  and reduced assurance honestly, mask network/display units in Rescue mode,
  and never auto-erase in Wipe mode. `write-usb.sh` checks ISO hash before
  touching a device, requires an entire unmounted disk/loop larger than the
  ISO, and requires typed device confirmation or an explicit
  `--yes-destroy-device` flag. Status reporting is not firmware/hardware
  attestation.
- **LL-034 — Secure Boot must boot signed UKIs, not sign arbitrary fallback
  kernels.** Debian's signed shim/GRUB verify MOK-signed PE images, so assembly
  creates per-mode/override UKIs with the verity root hash embedded and signs
  only those UKIs; leaving `/live/vmlinuz` unsigned prevents a tampered
  `grub.cfg` from bypassing the UKI command line under Secure Boot. The
  Debian kernel uses the secondary trusted keyring (UEFI db + MOK) for
  `DM_VERITY_VERIFY_ROOTHASH_SIG_SECONDARY_KEYRING`, which is now part of the
  required-config manifest. `partition-usb.sh` only appends GPT partition 2
  after the ISO hybrid partition, refuses existing/mounted targets, and is
  reachable from `write-usb.sh` only under the same explicit destructive
  confirmation.

## 9. Official References

- Debian Live Manual — https://live-team.pages.debian.net/live-manual/html/live-manual/index.en.html
- Debian Secure Boot — https://wiki.debian.org/SecureBoot
- Unified Kernel Image specification — https://uapi-group.org/specifications/specs/unified_kernel_image/
- Linux dm-verity — https://docs.kernel.org/admin-guide/device-mapper/verity.html
- cryptsetup / LUKS2 — https://gitlab.com/cryptsetup/cryptsetup
- systemd service/unit documentation — https://www.freedesktop.org/software/systemd/man/latest/
- NetworkManager documentation — https://networkmanager.dev/docs/
- nftables wiki — https://wiki.nftables.org/wiki-nftables/index.php/Main_Page
- WireGuard quick start — https://www.wireguard.com/quickstart/
- Proton VPN WireGuard configuration — https://protonvpn.com/support/wireguard-configurations
- RiseupVPN for Linux — https://riseup.net/en/vpn/linux
- Cloudflare WARP / wgcf — https://github.com/ViRb3/wgcf
- Tor Project support and specs — https://support.torproject.org/ and https://spec.torproject.org/
- Tor Browser — https://www.torproject.org/download/
- Tailscale Linux — https://tailscale.com/kb/1185/linux
- Google Chrome for Linux — https://www.google.com/chrome/
- Brave for Linux — https://brave.com/linux/
- Chromium (Debian) — https://packages.debian.org/trixie/chromium
- ungoogled-chromium — https://github.com/ungoogled-software/ungoogled-chromium
- Android command-line tools — https://developer.android.com/studio/command-line
- Android command-line tools downloads/checksums — https://dl.google.com/android/repository/repository2-3.xml
- Android NDK — https://developer.android.com/ndk
- Debian backports — https://backports.debian.org/Instructions/ and https://packages.debian.org/trixie-backports/hyprland
- Qubes OS Debian domU repository — https://deb.qubes-os.org/r4.3/vm/ and https://www.qubes-os.org/doc/repository/
- Fedora mock — https://rpm-software-management.github.io/mock/
- Gentoo Catalyst — https://wiki.gentoo.org/wiki/Catalyst
- Linux kernel checkpatch — https://docs.kernel.org/dev-tools/checkpatch.html
- Debian live-build manual (`--debian-installer live`) — https://live-team.pages.debian.net/live-manual/
- Debian Installer launcher / Calamares — https://wiki.debian.org/DebianInstaller and https://calamares.io/
- age encryption — https://age-encryption.org/
- rclone documentation — https://rclone.org/docs/
- Quad9 DNS — https://www.quad9.net/
- systemd-resolved — https://www.freedesktop.org/software/systemd/man/latest/systemd-resolved.service.html
- Tor DNS / SOCKS — https://spec.torproject.org/socks-extensions.html
- udisks2 — https://www.freedesktop.org/software/udisks/udisks2-api/latest/
- QEMU/KVM — https://www.qemu.org/docs/master/ and https://docs.kernel.org/virt/kvm/
- libvirt — https://libvirt.org/docs.html
- Wine — https://www.winehq.org/ ; Proton — https://github.com/ValveSoftware/Proton
- Bottles — https://usebottles.com/ ; Lutris — https://lutris.net/
- Remmina — https://remmina.org/ ; RustDesk — https://rustdesk.com/ ; TigerVNC — https://tigervnc.org/
- LocalSend — https://localsend.org/ ; KDE Connect — https://kdeconnect.kde.org/
- libimobiledevice — https://libimobiledevice.org/ ; BlueZ — https://www.bluez.org/
- LibreOffice — https://www.libreoffice.org/ ; Pandoc — https://pandoc.org/ ; Calibre — https://calibre-ebook.com/
- Okular — https://okular.kde.org/ ; Vim — https://www.vim.org/ ; WeeChat — https://weechat.org/
- Polite note on desktop research: upstream docs + GitHub activity + Reddit r/unixporn + wider web are consulted at chooser/theme phase (see ROADMAP Phase 4).

## 10. Appendix

The portable AI workstation USB is a signed Debian 13 live image with encrypted
Btrfs persistence, fail-closed per-egress networking (Proton, RiseupVPN, Tor,
WARP, Tor-over-VPN, VPN-over-Tor; direct host path), never-auto ISP/DHCP DNS
with Quad9 default, GUI-first control/context menus with TUI fallback, visible
user-mounted storage, cross-device sharing, portable VMs and Windows
compatibility layers, and uniform Pi/OpenCode configuration. See
`ARCHITECTURE.md` for detailed design, `TOOLS-AND-APPLICATIONS.md` for the full
application/tool catalog, and `HANDBOOK.md` for the planned user and build
interface.
