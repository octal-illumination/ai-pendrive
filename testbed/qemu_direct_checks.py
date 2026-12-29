#!/usr/bin/env python3
# Note: This code is purely AI-generated.
"""Build and evaluate guest-side smoke commands for direct QEMU boots."""

import re

TOOLS = (
    "fish vim git jq curl cryptsetup btrfs parted lsblk lspci lsusb sudo "
    "ai-control ai-dns ai-net ai-run ai-vault ai-mount ai-persistence ai-stick "
    "ai-vm ai-repo ai-storage"
).split()

VIRT_PACKAGES = (
    "qemu-system-x86 qemu-utils libvirt-daemon-system libvirt-clients "
    "virt-manager virtinst virt-viewer ovmf swtpm swtpm-tools spice-vdagent "
    "dnsmasq-base libguestfs-tools"
).split()
BUILD_PACKAGES = (
    "live-build debootstrap mmdebstrap pbuilder sbuild rpm bmake clang llvm "
    "sparse coccinelle linux-headers-amd64"
).split()
ANDROID_PACKAGES = (
    "android-sdk android-sdk-build-tools android-sdk-platform-tools adb "
    "fastboot gradle kotlin default-jdk"
).split()
DESKTOP_XFCE_PACKAGES = (
    "xfce4 xfce4-session lightdm lightdm-gtk-greeter firefox-esr chromium "
    "thunderbird libreoffice-writer vlc gimp okular zathura remmina "
    "virt-manager qemu-system-x86 libvirt-daemon-system wine wine64 "
    "build-essential python3 nodejs npm rustc cargo golang-go "
    "android-sdk-platform-tools age sshfs rclone"
).split()

PROFILE_PACKAGES = {
    "android": ANDROID_PACKAGES,
    "dev": BUILD_PACKAGES,
    "desktop-xfce": DESKTOP_XFCE_PACKAGES,
}
DESKTOP_PROFILES = {"desktop-xfce", "desktop-kde", "desktop-sway", "desktop-hyprland"}


def _packages_for(profile):
    pkgs = list(VIRT_PACKAGES)
    if profile in DESKTOP_PROFILES:
        pkgs.extend(BUILD_PACKAGES)
        pkgs.extend(ANDROID_PACKAGES)
    elif profile == "android":
        pkgs.extend(ANDROID_PACKAGES)
        pkgs.extend(BUILD_PACKAGES)
    elif profile == "dev":
        pkgs.extend(BUILD_PACKAGES)
        pkgs.extend(ANDROID_PACKAGES)
    pkgs.extend(PROFILE_PACKAGES.get(profile, []))
    return list(dict.fromkeys(pkgs))


def build_command(profile):
    """Return the shell command block sent to the guest serial console."""
    tools = " ".join(TOOLS)
    profile_block = ""
    if profile != "core":
        pkg_list = " ".join(_packages_for(profile))
        profile_block = (
            f"for p in {pkg_list}; do "
            "s=$(dpkg-query -W -f='${Status}' \"$p\" 2>/dev/null || true); "
            "[[ \"$s\" == *\"install ok installed\"* ]] || echo \"MISSINGPKG:$p\"; "
            "done\n"
        )
        if profile == "desktop-xfce":
            profile_block += (
                "echo \"LIGHTDM_ENABLED=$(systemctl is-enabled lightdm 2>/dev/null || true)\"\n"
            )
    return (
        "echo __AI_SMOKE_BEGIN__\n"
        "id\n"
        "grep -E '^(PRETTY_NAME|VERSION_CODENAME)=' /etc/os-release\n"
        "uname -r\n"
        "cat /proc/cmdline\n"
        "findmnt -n -o FSTYPE,SOURCE /\n"
        "mount | grep -E 'squashfs|overlay' || true\n"
        "export PATH=\"$PATH:/usr/sbin:/sbin\"\n"
        f"for c in {tools}; do command -v \"$c\" || echo \"MISSING:$c\"; done\n"
        "echo \"IPV6_DISABLE=$(cat /proc/sys/net/ipv6/conf/all/disable_ipv6 2>/dev/null || echo missing)\"\n"
        "cat /run/ai-pendrive/boot.env 2>/dev/null || true\n"
        "ai-dns print quad9\n"
        "ai-vault status\n"
        "ai-net status\n"
        "ai-mount list | head -5\n"
        "ip -br addr\n"
        "nmcli device status\n"
        "echo __AIRGAP_BEGIN__\n"
        "sudo ai-run --egress airgap -- sh -c 'ip -br addr' 2>&1 || true\n"
        "echo __AIRGAP_END__\n"
        f"{profile_block}"
        "echo __PERSIST_BEGIN__\n"
        "sudo parted -s /dev/vda mklabel gpt mkpart primary 1MiB 100% >/dev/null 2>&1 || true\n"
        "sudo partprobe /dev/vda >/dev/null 2>&1 || true\n"
        "sudo udevadm settle >/dev/null 2>&1 || true\n"
        "sleep 3\n"
        "sudo env AI_PERSIST_PASSPHRASE=smoke-pass ai-persistence format "
        "--device /dev/vda1 --yes-destroy 2>&1\n"
        "echo FORMAT_RC:$?\n"
        "sudo env AI_PERSIST_PASSPHRASE=smoke-pass ai-persistence unlock "
        "--device /dev/vda1 2>&1\n"
        "echo UNLOCK_RC:$?\n"
        "sudo ai-persistence status 2>&1\n"
        "sudo ai-persistence lock 2>&1\n"
        "echo LOCK_RC:$?\n"
        "echo __PERSIST_END__\n"
        "echo __AI_SMOKE_END__\n"
    )


def _block(output, name):
    match = re.search(
        rf"(?:^|\r)__{name}_BEGIN__\r?\n(.*?)(?:^|\r)__{name}_END__\r?$",
        output, re.M | re.S,
    )
    return match.group(1) if match else ""


def evaluate(output, profile):
    """Return named boolean checks from captured guest output."""
    airgap = _block(output, "AIRGAP")
    persist = _block(output, "PERSIST")
    checks = {
        "debian_trixie": "VERSION_CODENAME=trixie" in output,
        "live_cmdline": "boot=live" in output,
        "live_rootfs": "overlay" in output or "squashfs" in output,
        "all_core_tools": "MISSING:" not in output,
        "boot_state_ephemeral": 'AI_MODE="ephemeral"' in output,
        "ipv6_denied_default": "IPV6_DISABLE=1" in output,
        "dns_quad9_default": "DNS=9.9.9.9#dns.quad9.net" in output,
        "airgap_isolated": "lo " in airgap and "eth" not in airgap,
        "persistence_luks_btrfs": (
            "FORMAT_RC:0" in persist
            and "UNLOCK_RC:0" in persist
            and "status=unlocked" in persist
            and "LOCK_RC:0" in persist
        ),
    }
    if profile != "core":
        checks["profile_packages"] = "MISSINGPKG:" not in output
    if profile == "desktop-xfce":
        checks["lightdm_enabled"] = "LIGHTDM_ENABLED=enabled" in output
    return checks
