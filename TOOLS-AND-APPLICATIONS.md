<!-- HTML sibling: regenerate ONLY via the workspace docs generator script — Rule 18c left-aligned CSS. Never hand-roll pandoc. -->
# Portable AI Workstation USB — Tools and Applications Catalog

> **Note:** All documentation and code in this project are purely AI-generated.

## Purpose and Status

This is the single planned/current inventory of all GUI and TUI applications
and tools to be installed or offered in the portable AI workstation image. The
image layers and runtime commands implement the subset shown as installed in
`PROJECT_CONTEXT.md`; remaining entries follow `ROADMAP.md`. Use this Markdown
file with
any Markdown reader (`glow`, `mdcat`, `bat`, `less`, Zathura/Okular) or view the
HTML sibling. The same catalog feeds the chooser in `config/chooser/`
(`applications.html`, `applications.csv`, `applications.xlsx`).

Default / GUI / TUI columns indicate the intended surface. Items marked
"Chooser" are offered for selection and may not all be preinstalled; items
marked "Installed" are part of the planned default image. Vim is the default TUI
editor. Irssi is intentionally **not** included; WeeChat is the IRC TUI.

## 1. File Managers

| Surface | Tool | Status / Notes |
|---|---|---|
| Pre-build selection | `config/chooser/software-groups.html` | Browser-openable groups/categories checkbox selector generated from `software-catalog.json`; Save downloads `software-selection.json` for `config/software-selection.json`; build includes only selected optional packages/repos |
| GUI | Thunar | Installed default (Xfce); context-menu sharing, conversion, egress launch, device actions |
| GUI | Dolphin | Installed for KDE Plasma; same shared context actions |
| GUI | Nautilus, Nemo, PCManFM-Qt | Chooser options |
| TUI | Yazi | Installed default TUI candidate; fast previews, image/archive preview support |
| TUI | ranger, nnn, mc | Installed/chooser alternatives; complete CLI fallback |
| CLI | coreutils, findutils, fd, fzf, ripgrep, bat, tree, eza, lf | Installed terminal helpers |

## 2. Text Editors, Coding Editors and IDEs

| Surface | Tool | Status / Notes |
|---|---|---|
| TUI | Vim | **Default TUI editor** |
| TUI | Neovim, Helix, Emacs (terminal), nano | Installed/chooser alternatives |
| GUI | Kate, Mousepad, gedit-class editor | Installed/chooser basic editors |
| GUI/IDE | VSCodium | Installed where packaging allows, side by side with VS Code; AI extensions use vault credentials and chosen egress |
| GUI/IDE | Visual Studio Code | Installed where permitted, side by side with VSCodium; AI extensions configured the same way |
| GUI/IDE | Cursor, Zed, JetBrains Toolbox (IDEA/PyCharm/etc.), Android Studio | Chooser/optional installers |
| AI assistant extensions | Cline/Roo-class, Continue-class, harness-specific extensions | Installed/chooser with keys from vault and selected egress; Pi/OpenCode remain first-class harnesses |

## 3. TUI Applications and Document Readers

| Surface | Tool | Status / Notes |
|---|---|---|
| TUI docs | glow, mdcat, bat, less, lesspipe | Installed; Markdown and text reading |
| TUI docs | pdftotext + less, w3m/lynx | Installed/chooser; PDF/HTML reading in terminal |
| TUI images | chafa, viu, timg | Installed; terminal image previews |
| TUI system | btop, htop, ncdu, ranger/yazi, lazydocker (optional), tig/lazygit | Installed; monitoring and file/navigation |
| TUI network | nmtui, nethogs/iftop, bandwhich (optional), iw, ethtool, mtr/traceroute, dig | Installed |
| TUI files | lf, mc, nnn | Chooser/fallback |

## 4. Documents and Document Conversion

| Surface | Tool | Status / Notes |
|---|---|---|
| GUI reader | Okular | Installed; PDF, EPUB, DjVu, CHM, images, and other formats via plugins |
| GUI reader | Zathura, Evince | Installed/chooser PDF/DjVu/EPUB readers |
| GUI suite | LibreOffice (Writer, Calc, Impress, Draw, Math) | Installed; all common office formats |
| GUI ebook | Calibre | Installed; ebook library and format conversion |
| CLI conversion | Pandoc | Installed; Markdown/DOCX/HTML/EPUB/LaTeX/ODT conversions |
| CLI conversion | LibreOffice headless (`--convert-to`) | Installed; office document conversion |
| CLI conversion | ebook-convert (Calibre) | Installed; ebook formats |
| CLI/PDF | poppler-utils (`pdftotext`, `pdftoppm`, `pdfinfo`, `pdfunite`), qpdf, Ghostscript | Installed; extraction, split/merge, repair |
| OCR | Tesseract OCR + OCRmyPDF (optional) | Installed/chooser; scan-to-text |
| CLI office helpers | antiword, catdoc, unrtf, pandoc filters | Chooser/optional for legacy formats |

## 5. Images and Graphics

| Surface | Tool | Status / Notes |
|---|---|---|
| GUI viewer | qimgv | Candidate default; lightweight, fast, scrolls through folders, supports animated/wide formats |
| GUI viewer | nomacs | Candidate default/chooser; lightweight, broad codec support, slideshow and scrolling |
| GUI viewer | imv, nsxiv, feh, gThumb, Gwenview | Chooser alternatives |
| TUI viewer | chafa, viu, timg | Installed terminal previews |
| Codecs | WebP, AVIF, HEIF, JPEG XL, RAW, TIFF, SVG, PNG, JPEG | `libwebp`, `libavif`, `libheif`, `libjxl`, `libraw`, `librsvg`, ImageMagick/GraphicsMagick delegates installed where available |
| Editing | GIMP (chooser/optional), ImageMagick, GraphicsMagick | Installed CLI; GUI optional |

## 6. Video Players and Tools

| Surface | Tool | Status / Notes |
|---|---|---|
| GUI | mpv | Default video player |
| GUI | VLC, Haruna | Installed/chooser alternatives |
| TUI/CLI | mpv --vo=tct / tplay, ffplay, ffmpeg, yt-dlp | Installed CLI media tools |
| Editing | Kdenlive, Shotcut (chooser/optional), HandBrake (optional), MKVToolNix | Chooser/optional; ffmpeg installed |

## 7. Music and Audio

| Surface | Tool | Status / Notes |
|---|---|---|
| GUI | Audacious, Strawberry | Installed/chooser music players |
| TUI | cmus, ncmpcpp | Installed TUI players |
| CLI/tools | ffmpeg, sox (optional), mpv, pipewire/wireplumber, pavucontrol | Installed audio stack |
| Other | Rhythmbox, Elisa, Clementine (chooser) | Chooser options |

## 8. Web Browsers

| Surface | Tool | Status / Notes |
|---|---|---|
| GUI | Google Chrome, Chromium, ungoogled-chromium, Brave, Tor Browser | Installed; per-egress isolated `--user-data-dir`; Tor Browser primary for Tor |
| Chooser | Firefox/Floorp/LibreWolf | Chooser options with same egress isolation |

## 9. Communication and Collaboration

| Surface | Tool | Status / Notes |
|---|---|---|
| GUI | Telegram Desktop | Installed; egress-selectable, vault credentials |
| GUI | Discord | Installed; egress-selectable |
| GUI/Matrix | Element | Installed default Matrix client |
| GUI/Matrix | Fractal, Nheko, SchildiChat, Cinny | Installed/chooser Matrix alternatives |
| TUI/Matrix | Gomuks | Chooser/optional TUI Matrix client |
| GUI | Signal Desktop | Installed; egress-selectable |
| GUI/chooser | Mattermost | Listed in chooser (not necessarily preinstalled) |
| TUI/IRC | WeeChat | Installed IRC TUI; irssi is intentionally excluded |
| Chooser | HexChat, Thunderbird, other Matrix/chat clients | Optional chooser entries |

## 10. Remote Desktop and Remote Access

| Surface | Tool | Status / Notes |
|---|---|---|
| GUI | Remmina + FreeRDP | Installed; RDP/VNC/SPICE client |
| GUI | RustDesk | Installed; self-hostable remote desktop client/server; no auto-start daemon |
| GUI/VNC | TigerVNC, wayvnc | Installed/chooser; server only on explicit enable |
| CLI | xfreerdp, remmina --connect, vncviewer, ssh, mosh, rsync | Installed helpers |

## 11. File Sharing and Device Transfer

| Surface | Tool | Status / Notes |
|---|---|---|
| GUI/context | LocalSend | Installed; Wi-Fi/LAN sharing to Android, iPhone, Linux, macOS, Windows |
| GUI/context | KDE Connect / GSConnect | Installed; Android integration |
| GUI/browser | PairDrop, OpenDrop | Chooser/optional browser-based transfer |
| GUI/context | Blueman + BlueZ/OBEX | Installed; Bluetooth send/receive (iOS Bluetooth limits documented) |
| USB Android | mtp-tools, gvfs-mtp, jmtpfs, go-mtpfs | Installed |
| USB iPhone | libimobiledevice, usbmuxd, ifuse | Installed |
| TUI/CLI | croc, qrcp, magic-wormhole, scp, rsync, smbclient, sshfs | Installed/chooser fallbacks |

## 12. Virtual Machines and Windows Compatibility

| Surface | Tool | Status / Notes |
|---|---|---|
| GUI | virt-manager, GNOME Boxes (optional) | Installed/chooser; QEMU/KVM/libvirt backend |
| GUI/CLI | QEMU/KVM, libvirt, OVMF/UEFI, swtpm, virtio, SPICE/virt-viewer, libguestfs-tools, `ai-vm` | Installed in non-core shared layer; `ai-vm check/create/list/start/manager`; Windows/Linux/Android/Hackintosh guests from user media |
| Storage | internal pendrive, mounted external drive, second pendrive | Selected per VM; never auto-mounted |
| Windows apps | Wine, Winetricks, Bottles, Lutris, Steam Play/Proton, DXVK/VKD3D, Vulkan, Proton-GE | Installed/selectable; managed prefixes, stronger isolation via GPU-passthrough VM |
| Android guests | Android-x86/emulator/Waydroid-compatible options; `ai-vm android` | QEMU/KVM preinstalled; Google emulator/AVD image added post-boot via Android Studio/sdkmanager; user-supplied media |
| Remote/optional | Looking Glass, VFIO GPU passthrough | Optional where hardware supports IOMMU |

## 13. Networking, VPN, Tor and DNS

| Surface | Tool | Status / Notes |
|---|---|---|
| GUI/tray | `ai-control`, `ai-tray`, NetworkManager connection editor | Installed planned runtime; GUI-first control plane |
| CLI/TUI | `ai-net`, `ai-dns`, `nmcli`, `nmtui`, `dig`, `mtr`, `nft`, `ip`, `wg`, `openvpn` | Installed |
| Egress | Proton (WireGuard), RiseupVPN, Tor, Cloudflare WARP, direct, airgap, Tailscale (manual), `tor+vpn:<provider>`, `vpn+tor:<provider>` | Installed planned; VPN-over-Tor requires TCP-capable transport and fails closed otherwise |
| DNS | Quad9 DoH/DoT default; Cloudflare, Google, Mullvad, NextDNS, custom, explicit ISP DNS only by manual UI/text choice | Installed; never automatic ISP/DHCP DNS; fail closed; `ai-dns test`/Network Doctor |
| Tor | tor, privoxy, torsocks, Tor Browser | Installed; universal egress with `socks5h`/Tor DNSPort |

## 14. Development Tools

| Area | Tools | Status / Notes |
|---|---|---|
| Core/kernel | build-essential, GCC, Clang/LLVM/LLD, linux-headers/source, gdb, lldb, strace, ltrace, perf, bpftrace, pahole, sparse, coccinelle, checkpatch, cmake, meson, ninja, pkg-config, git, quilt, patch, ccache | Shared build layer installed (clang/llvm/lld, headers/source, sparse, coccinelle, cmake, meson, ninja, gdb, strace, etc.); checkpatch script comes with linux-source; perf/bpftrace/ccache optional |
| Debian | dpkg-dev, debhelper, devscripts, debootstrap, sbuild, pbuilder, lintian, piuparts | Shared build layer installed (debootstrap, mmdebstrap, pbuilder, cowbuilder, sbuild, schroot, devscripts, debhelper, quilt, lintian, live-build) |
| RPM/Gentoo | rpmbuild, mock, rpmdevtools; catalyst, Portage/stage tooling | Shared layer installs rpm/rpm2cpio; optional `ai-repo` profiles `fedora-mock` (official Fedora 44 `mock` in Podman, disabled by default) and `gentoo-catalyst` (official Gentoo stage3 + Catalyst in Podman, disabled by default) build local images on first use and isolate builds from the live system |
| Qubes | Qubes builder/Qubes-builder-v2 tooling in dedicated builder VM/container; no dom0 packages on live image | Optional `ai-repo` profile `qubes-os` configures the official Qubes OS 4.3 Debian trixie domU repo with the bundled official signing key (fingerprint verified) but is disabled by default and requires explicit confirmation; use only in a dedicated Qubes template/builder VM, never install dom0 packages in the live image |
| BSD | bmake, Clang/LLD, QEMU system emulation, BSD dev notes | Shared layer installs bmake/Clang/QEMU; isolated VMs/containers |
| Languages | C/C++, Rust, Go, Node 24/pnpm/Bun, Python 3.13/uv/pipx, Ruby, PHP/Composer, Lua, Perl, R, .NET, Java Temurin 17/21, Kotlin, Gradle, HTML/CSS, SQL/PostgreSQL/MariaDB/SQLite/Redis | Installed planned (core+desktop-xfce baseline includes C/C++, Rust, Go, Node, Python, Java, Kotlin, Gradle, SQLite) |
| Android | SDK command-line tools, platform-tools, build-tools, NDK, system images/AVD, emulator, repo, adb, fastboot, Android Studio optional | Debian SDK layer is selectable in `software-groups.html` (default) and installs android-sdk/common/build-tools/platform-tools, adb/fastboot, aapt/apksigner/zipalign/aidl/apktool, JDK, Gradle, Kotlin; optional Google cmdline-tools selection/repo downloads official cmdline-tools with SHA-1 verification into the ISO (license acceptance + explicit sdkmanager install of emulator/NDK/platforms/AVDs at runtime); `ai-vm android` finds `/opt/ai/tools/android-sdk`; KVM preinstalled |
| Apple | Cross-build notes, `ai-remote` macOS/Tailscale helper | Docs/remote workflow; building/notarizing requires real Mac |
| Containers | Podman, Buildah, Skopeo, Distrobox, bubblewrap, slirp4netns, libvirt/QEMU/virt-manager; `ai-repo` container profiles | Shared hardware layer installs Podman/Buildah/Skopeo/Distrobox/bubblewrap/slirp4netns/rootlesskit/fuse-overlayfs/uidmap/catatonit on every profile including core; `ai-mock`/`ai-catalyst` run official Fedora/Gentoo builder images |

## 15. Shell, Desktop, Terminal and System Utilities

| Surface | Tool | Status / Notes |
|---|---|---|
| Shell | fish (default profile), bash (fallback/rescue), less, vim | Installed |
| Desktops | Xfce (default/no-GPU), KDE Plasma Wayland, Sway, Hyprland | Installed profiles; Hyprland resolved from official Debian `trixie-backports` (`--backports true` for desktop-hyprland); research-backed final default/theme in chooser phase |
| Window modes | Free (default KDE-like floating/snapping), Floating, Tiled, WM-specific layouts | Installed helpers; switch via tray/context menu/hotkeys |
| Terminals | Konsole, Xfce Terminal, foot, Alacritty, WezTerm | Installed/chooser |
| Tray/menu | `ai-tray` SNI/AppIndicator, Whisker/Kickoff/Wofi/fuzzel/Waybar integration | Installed planned |
| Storage/logs | `ai-storage status|check|prune`, journald caps, logrotate, tmpfiles | Installed; bounded 256M journal/7d retention, 25M log rotation, 2GB free-space check, safe log prune |
| USB install | Debian live-installer (`--debian-installer live`), `debian-installer-launcher`, `ai-stick install-usb`, `ai-install-usb.desktop` | Installed; boot installer or launch from live desktop to install updateable full system on a separate target USB/disk |
| Wallpapers | `assets/wallpapers/` shared folder; `ai-wallpaper` next/prev/random/auto | Installed planned; context menu/tray/hotkeys/TUI |
| Backups/storage | restic, borgbackup, rclone, rsync, udisks2, gvfs, cryptsetup, btrfs-progs, smartmontools, nvme-cli | Installed |
| Diagnostics | btop, htop, ncdu, smartmontools, nvme-cli, ddrescue (recovery only), journalctl, dmesg | Installed |
| Local models (optional) | llama.cpp, Ollama | Optional profile/chooser |

## 16. Application Chooser and Custom Entries

The chooser is available in `config/chooser/`:

- `applications.html` — interactive offline form with category tables, default
  candidates, custom application name and URL/link boxes, and JSON export.
- `applications.csv` — spreadsheet-importable catalog.
- `applications.xlsx` — Excel-compatible workbook of the same catalog.

Use the custom name/link boxes for any app not listed (for example a personal
tool or GitHub release). `ai-chooser` (planned) applies selections to the
profile generator. `ai-app` (planned) installs chosen optional apps with
signature checks. The chooser is data/config only at this stage; no installer
runs until implemented.

## 17. Wallpapers, Themes and Window Modes

- Place wallpaper images (PNG/JPEG/WebP/AVIF/SVG) in `assets/wallpapers/`.
- Desktops/WMs read the same folder; cycle manually (next/previous/random) or
  automatically via `ai-wallpaper`, desktop/tray context menu, or hotkeys.
- Default window mode is **Free** (KDE-like floating/snapping with optional
  tiling); choose Floating, Tiled, or WM-specific layouts from the same menu.
- Final desktop/theme/wallpaper defaults are selected in the research/chooser
  phase (upstream docs, GitHub activity, r/unixporn, wider web).

## 18. Catalog Maintenance

- Update this file, `ARCHITECTURE.md` Section 11, and `config/chooser/` together
  whenever a tool is added or removed (SPECIFICATION LL-018).
- Keep TUI defaults: Vim editor, Yazi file-manager candidate; WeeChat instead of
  irssi; VSCodium and VS Code side by side where possible.
- No secrets, credentials, or personal links belong in this catalog or chooser.
