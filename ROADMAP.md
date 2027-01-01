<!-- HTML sibling: regenerate ONLY via the workspace docs generator script — Rule 18c left-aligned CSS. Never hand-roll pandoc. -->
# Portable AI Workstation USB — Roadmap

> **Note:** All documentation and code in this project are purely AI-generated.

Requirements and design baseline: `SPECIFICATION.md` and `ARCHITECTURE.md`.
Application/tool catalog: `TOOLS-AND-APPLICATIONS.md` (mirrored by
`config/chooser/`). Each phase requires explicit user permission before
implementation, build, or destructive hardware work (workspace Rule 1 / Rule 24).

## Phase 0 — Documentation, Catalog and Scaffold (Complete)

- [x] Approved architecture baseline (`ARCHITECTURE.md`)
- [x] Specification, handbook, project context, roadmap, and tools catalog
- [x] HTML siblings generated via sanctioned script
- [x] Directory scaffold for auto/config/runtime/providers/profiles/assets/scripts/testbed/docs
- [x] HTML + CSV + XLSX application chooser generated from one catalog
- [x] Shared `assets/wallpapers/` directory for all desktop/WM profiles
- [x] Project `logs/` ledgers and runtime subdirectories
- [x] Project `.gitignore`

Completion: all core docs exist, catalog/chooser assets exist, pointers valid,
HTML check clean, logs current.

## Phase 1 — Build and Secure Boot Foundation

- [x] Decide standalone project git boundary / commit policy — standalone public GitHub repository, `main` branch, commit per logical change, runtime/secret paths ignored, no personal paths/usernames
- [x] Create isolated Debian 13 build environment definition and pinned snapshot config
- [x] Implement minimal `live-build` configuration and core package lists
- [x] Phase 1 integrity/signing helper scripts + offline tests (dm-verity, MOK PE signing, LUKS2/Btrfs formatter, assembly wiring)
- [x] Implement partitioning: LUKS2 authenticated encrypted Btrfs persistence + dm-verity root (`partition-usb.sh` appends GPT partition 2 type 8309 after the ISO hybrid partition, formats LUKS2 hmac-sha256 integrity + Btrfs via `make-persistence.sh`; `write-usb.sh --with-persistence` wires it; dm-verity sidecars + root hash embedded in UKI cmdline)
- [x] Build signed UEFI boot chain: shim/GRUB/UKI + project cert/MOK enrollment media (`assemble-iso.sh` verifies shim/GRUB, builds 8 per-profile UKIs via `make-uki.sh`/`ukify` + `systemd-boot-efi`, signs only UKIs with project MOK key, embeds root hash/enforce flag/override signatures in signed UKI cmdlines, ships `/live/mok` + rootfs DER/enrollment text; hosted builds remain unsigned baseline)
- [x] Add non-Secure-Boot boot path with clear reduced-assurance reporting
- [x] Implement boot menu modes: Ephemeral, Persistent, Snapshot, Rescue, Wipe (per-profile UKIs + GRUB chainloader menu; `ai-boot-setup`/`ai-persistence` enforcement and offline tests cover mode/signed-override semantics)
- [x] Implement signed boot overrides for IPv6 enable and stable MAC (build-time RSA `ai.sig.*` token signing embedded in signed UKI command lines; runtime `ai-boot-setup` verifies against embedded project boot certificate and fails closed on unsigned/mismatched overrides; offline tests cover signed, unsigned, and mismatched cases)
- [x] Release-pipeline scaffold: workflows, chunked components/releases, local-only key generation/backup, streaming verified fetch, gdrive-crypt mirror scripts
- [x] Cloud build/assemble/sign/publish `v0.2.1`/`v0.2.2`/`v0.2.3`/`v0.2.4-desktop-xfce` + KVM QEMU smoke pass (direct checks + UEFI XFCE desktop OCR; v0.2.3 validates the Phase 1 UKI/verity/partitioning pipeline)
- [x] Public repo hygiene: secret audit + personal-path/username scrub before public visibility
- [x] Complete live-build image implementation and working `build-image.sh`/`verify-release.sh`/`write-usb.sh` end-to-end under 150 lines each (all remain <=150 lines; release metadata/ISO hash/size verification and interactive/flags device confirmation covered by offline tests; v0.2.3 fresh cloud build + KVM smoke validated the new pipeline ISO)
- [x] Implement `scripts/write-usb.sh` with explicit device confirmation and no auto-guess

Completion: implementation complete — reproducible image assembly builds signed
UKIs/verity/persistence layout, release metadata/ISO verification and write
safety are test-covered, and boot modes/signed overrides fail closed. Offline
and assembly tests cover the security gates; fresh cloud build + KVM smoke
completed for `v0.2.4-desktop-xfce` (hosted unsigned baseline). Physical
MOK/Secure Boot signed-hardware validation remains a manual follow-up.

## Phase 2 — Vault, Storage, and Shells

- [x] Implement `ai-vault` (encrypted vault, credential helper, unlock/auto-lock)
- [x] Wire vault into shell/app/AI credential loading with no plaintext default
- [x] Set fish default using current profile; implement bash fallback + rescue shell
- [x] Implement safe `NODE_OPTIONS` conditional sizing and vault-aware key loader
- [x] Implement universal storage access policy
- [x] Implement file-manager device visibility: show all detected devices unmounted
- [x] Implement click-to-mount read-write and right-click read-only mount/unmount via `ai-mount`
- [x] Implement safe `ai-stick` mount/verify/backup helpers; never auto-mount
- [x] Install Tailscale package disabled at boot; document manual start

Completion: secrets materialize only via unlocked vault; fish/bash both work;
extra drives are visible but mount only on explicit user click/menu action.

## Phase 3 — Egress Fabric, DNS and Providers

- [x] Implement `ai-net` namespace lifecycle, nftables default-deny, leak checks
- [x] Implement direct host egress and airgap profiles
- [x] Implement Proton WireGuard config import and fail-closed namespace
- [x] Integrate official RiseupVPN client/helper and validate netns containment in QEMU
- [x] Implement Tor egress usable by any app; UDP fail-closed; DNS leak prevention
- [x] Implement Cloudflare WARP config generation/integration (reviewed `wgcf` or official path)
- [x] Implement Tor-over-VPN (`tor+vpn:<provider>`) profile
- [x] Implement VPN-over-Tor (`vpn+tor:<provider>`) via TCP-capable transport; fail closed when unsupported
- [x] Implement manual Tailscale start/optional persistence via user action
- [x] Implement DNS policy: Quad9 DoH/DoT default; Cloudflare/Google/Mullvad/NextDNS/custom and explicit ISP selectable
- [x] Enforce never-automatic ISP/DHCP DNS across all profiles; fail closed on resolver failure
- [x] Wire VPN provider DNS only when explicitly selected; Tor uses SOCKS/Tor DNS path
- [x] Implement DNS UI/text override and `ai-net test-dns` / `test-leak` suite
- [x] Verify IPv6 denied by default and MAC randomization/overrides across all modes

Completion: all egress profiles isolate, fail closed, pass DNS/IPv6/route leak
tests, never use ISP/DHCP DNS implicitly, and start no background traffic
without user action.

## Phase 4 — Desktop, GUI Control, Apps and Sharing

- [x] Configure Xfce default (no-GPU-compatible) plus KDE Plasma Wayland, Sway, Hyprland profiles
- [x] Implement GUI-first `ai-control` control center, `ai-tray` SNI/panel fallback, and right-click context menus
- [x] Ensure every runtime operation has a GUI/context-menu path plus complete TUI/CLI fallback
- [x] Implement window modes Free (default KDE-like floating/snapping), Floating, Tiled, and WM layouts with tray/menu/hotkey switching
- [x] Add pre-build software group/category HTML selector (`software-groups.html` + `software-catalog.json`) saving `software-selection.json`; build resolver includes only selected packages/repos
- [x] Implement runtime `ai-chooser` consuming `config/chooser/` HTML/CSV/XLSX (defaults + custom app name/link fields)
- [x] Generate `TOOLS-AND-APPLICATIONS.md` and chooser assets from one source; verify sync (LL-018)
- [x] Implement `ai-wallpaper` shared folder consumption plus auto/manual cycle via context menu, hotkey, tray, TUI
- [ ] Package initial browsers: Google Chrome, Chromium, ungoogled-chromium, Brave, Tor Browser
- [x] Implement `ai-browser` per-egress isolated `--user-data-dir` and proxy/namespace binding
- [ ] Package communication apps: Telegram, Discord, Element + Matrix clients, Signal, WeeChat (no irssi); Mattermost in chooser
- [ ] Package docs/images/media/TUI defaults: Vim, Yazi/ranger/nnn/mc, glow/mdcat/bat, Okular/Zathura/Evince/LibreOffice/Pandoc/Calibre, lightweight image viewers
- [ ] Package editors: VSCodium + VS Code side by side where packaging allows, Cursor/Zed/JetBrains/Android Studio/Neovim/Helix/Emacs options
- [x] Configure AI editor assistant integration with vault credentials and selected egress
- [x] Implement remote desktop tools/launchers: Remmina/FreeRDP, RustDesk, TigerVNC/wayvnc (no auto-start)
- [x] Implement `ai-share` + file-manager context actions: LocalSend/KDE Connect/PairDrop (Wi-Fi/LAN), BlueZ/Blueman/OBEX (Bluetooth), MTP/libimobiledevice/ifuse (USB)
- [x] Implement uniform Pi/OpenCode rules/config and `ai-agent`
- [x] Implement `ai-run --egress` and `ai-app list/add` deferred app installer
- [x] Implement `ai-remote` helper for macOS/Tailscale builds and tests
- [x] Implement boot minimalism check (no VPN/Tor/Tailscale/rclone/container/AI daemon auto-start)

Completion: all desktops show working menu/theme/tray and window modes; GUI and
TUI paths match; chooser applies selection; wallpaper cycling works across
desktops; browsers/apps/sharing/remote desktop work under selected egress; no
optional services auto-start.

## Phase 5 — VMs, Windows Compatibility, and Development

Shared layers now install QEMU/KVM (x86/ARM/RISC-V), libvirt/virt-manager/
virtinst/virt-viewer, OVMF/OVMF-IA32, swtpm-tools, SPICE, libguestfs-tools,
Linux/Debian/RPM build tooling, and Android SDK/build tools. The pinned trixie
snapshot main lacks Hyprland, Qubes packages, Google Android Emulator/NDK/
platform images, `mock`, `catalyst`, and the `checkpatch` package. `ai-repo`
now integrates official optional sources with documented trust/risk: Debian
`trixie-backports` enabled by default (Hyprland/libraries; `desktop-hyprland`
passes `--backports true`), builtin `kernel-checkpatch` extracted from
`linux-source` (enabled), and disabled-by-default profiles for Qubes OS 4.3
domU repo (official bundled key, template/builder VM only), Google Android
cmdline-tools (SHA-1 pinned, license + explicit sdkmanager installs), Fedora
44 `mock` Podman container, and Gentoo stage3 Catalyst Podman container.
Enabling a profile only configures trust/source or wrappers; packages/tools
remain explicit user actions. `config/software-selection.json` generated from
the browser HTML groups/categories chooser now drives the profile package list
when present; core + hardware/firmware layer are always included.

- [x] Install/configure QEMU/KVM, libvirt, virt-manager, OVMF/UEFI, swtpm, virtio, SPICE/virt-viewer
- [x] Add kernel config manifest verification hook + `MODULES=most` initramfs config; append shared hardware/firmware/storage/VPN/Podman layer to all profiles including core
- [x] Add Debian live-installer (`--debian-installer live`) + launcher/desktop/`ai-stick install-usb` installed-USB mode and bounded journald/logrotate/tmpfiles/`ai-storage` rules
- [ ] Verify kernel options/modules for KVM, VFIO, virtio, networking, and external storage
- [x] Implement `ai-vm`: Windows, Linux, Android, and Hackintosh/macOS guests from user-supplied media
- [x] Support VM disk placement on internal, external, or pendrive storage when mounted and space permits; never auto-mount/relocate
- [x] Document Hackintosh hardware compatibility and Apple licensing limits
- [x] Install Wine, Winetricks, Bottles, Lutris, Steam Play/Proton, DXVK/VKD3D/Vulkan, Proton-GE where available
- [x] Implement managed isolated prefixes and `ai-compat` launcher/rollback; document GPU-passthrough VM isolation
- [x] Add C/C++, Rust, JS/TS, Python, Java, Kotlin, PHP, HTML/CSS, SQL/databases toolchains
- [x] Add Linux/BSD/Qubes/Debian/Gentoo build tooling: kernel headers/source, clang/llvm, sparse/coccinelle/checkpatch, debootstrap/sbuild/pbuilder/debhelper/devscripts, mock/rpmbuild, catalyst/Portage notes, bmake/QEMU BSD dev notes
- [x] Integrate official optional repository profiles (`ai-repo`, GUI/TUI/CLI) with documented provenance/risk, confirmation rules, signed sources/key, checksum verification, container wrappers, and offline tests
- [x] Keep Qubes/build tooling in isolated builder VM/containers; no dom0 packages on live image
- [x] Add Android SDK, NDK, platform tools, and virtual Android emulator
- [x] Add Apple cross-platform development notes and `ai-remote` integration steps
- [ ] Verify sample builds for each requested ecosystem

Completion: guests boot with user-supplied media and comply with storage/licensing
limits; Windows compatibility prefixes launch; sample Linux/BSD/distro/Android
builds succeed or have documented environment requirements.

## Phase 6 — Verification and Release

### Acceptance Gates

| Gate | Pass condition |
|---|---|
| Build/sign | Reproducible image produced in isolated environment; SBOM and signatures verify |
| Secure Boot | Signed image boots with Secure Boot on; tampered boot/root/option rejected |
| Non-Secure Boot | Same image boots with Secure Boot off; unverified state clearly reported |
| Boot modes | Ephemeral, Persistent, Snapshot, Rescue, Wipe behave correctly |
| IPv6 default | IPv6 blocked in all modes by default; signed boot override enables it |
| MAC default | Random MAC by default on Wi-Fi/Ethernet; permanent/stable override works |
| Persistence | LUKS2 authenticated integrity; wrong passphrase denied; tamper refused |
| Universal storage | Same data paths visible to desktop, terminal, apps, agents; devices visible but never auto-mounted |
| Mount UX | Unmounted devices visible in file manager; click mounts RW; right-click offers read-only/RW/unmount |
| Egress | Direct, Proton, Riseup, WARP, Tor, Tor-over-VPN, VPN-over-Tor isolation and kill switch pass leak tests |
| Tor for all apps | CLI, Brave, Tor Browser, and arbitrary app can run under Tor profile; UDP fails closed |
| DNS policy | Quad9 default; provider list and custom option selectable in UI/text; ISP/DHCP DNS never automatic; leak tests pass |
| VPN-over-Tor | TCP-capable transport validated in QEMU; unsupported config fails closed with clear message |
| Providers | No system enforcement of Proton plan limits/P2P/count; provider infrastructure remains authoritative |
| Tailscale | Installed but disabled at boot; starts only on user action; optional persistent enable works |
| Vault | Only authorized key material materialized; auto-lock clears; no secrets in ISO/logs |
| GUI parity | Every operation has GUI/control-center/context-menu path and TUI/CLI fallback with matching semantics |
| AI uniformity | Pi/OpenCode and a future installed test harness receive identical rules, provider, key-scope, and egress config |
| Shell | Fish default profile works with vault hook; bash fallback and rescue shell work |
| Browsers | Five initial browsers present; per-egress `--user-data-dir` isolation verified; all launch correctly |
| Desktop/tray | All configured desktop profiles show working menu, theme, tray/StatusNotifier fallback, and window modes |
| Chooser/catalog | HTML/CSV/XLSX chooser matches TOOLS-AND-APPLICATIONS.md; custom name/link fields work; selection applies |
| Wallpapers | Shared folder visible to all desktops/WMs; manual/auto cycling via context menu, hotkey, tray, TUI |
| Comms/docs/media | Telegram/Discord/Element/Matrix/Signal/WeeChat installed; Okular/Zathura/Evince/LibreOffice/Pandoc/Calibre and lightweight image viewers present; Vim default; no irssi |
| Sharing/remote | LocalSend/KDE Connect/PairDrop, BlueZ/OBEX, MTP/libimobiledevice, and remote desktop tools work; iPhone limits documented |
| VMs/compat | QEMU/KVM runs user-supplied Windows/Linux/Android/Hackintosh guests from internal/external/pendrive storage; Wine/Proton/Bottles/Lutris launch |
| Dev/Android | C/C++/Rust/JS/Python/Java/Kotlin/PHP/databases, Linux/BSD/distro tools, Android SDK/NDK/emulator build/boot as documented |
| Minimal boot | Only essential services start; no VPN/Tor/Tailscale/rclone/container/AI daemon auto-start |
| Hardware | Final USB validation after QEMU gates and explicit hardware-test instruction |

- [x] All offline/QEMU/leak/build gates pass (offline suites + KVM smoke green)
- [ ] Final physical USB hardware validation (only after explicit user instruction)
- [x] Release notes, updated HANDBOOK/PROJECT_CONTEXT, archived logs

Completion: all gates pass with evidence logged; release artifacts signed and
verified. Physical hardware test is never started automatically.

## Open Decisions

Tracked in `SPECIFICATION.md` Section 2.4 (desktop/theme final choice, chooser
defaults, MOK enrollment UX, RiseupVPN/VPN-over-Tor validation, fish profile
tweaks, Android acceleration fallback, additional providers/harnesses, project
VM/Hackintosh validation).
