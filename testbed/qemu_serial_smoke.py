#!/usr/bin/env python3
"""Direct-kernel QEMU serial smoke test for the ai-pendrive live rootfs."""
# Note: This code is purely AI-generated.
import os
import re
import select
import subprocess
import time
from pathlib import Path

QEMU = "qemu-system-x86_64"
TOOLS = "fish vim git jq curl cryptsetup btrfs parted lsblk lspci lsusb sudo".split()


def choose_accel(requested):
    """Use KVM when permitted, otherwise fall back to TCG."""
    if requested != "auto":
        return requested
    kvm = Path("/dev/kvm")
    if kvm.exists() and os.access(kvm, os.R_OK | os.W_OK):
        return "kvm"
    return "tcg"


def qemu_cpu(accel):
    """Host CPU is valid only with KVM; TCG needs max."""
    return "host" if accel == "kvm" else "max"


def wait_for(proc, log, buf, pattern, timeout, pos=0):
    """Read serial output until regex matches; return updated buffer and offset."""
    rx = re.compile(pattern, re.M)
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        match = rx.search(buf, pos)
        if match:
            return buf, match.end()
        ready, _, _ = select.select([proc.stdout], [], [], 1)
        if ready:
            chunk = os.read(proc.stdout.fileno(), 65536)
            if not chunk:
                break
            log.write(chunk)
            log.flush()
            buf += chunk.decode("utf-8", "replace")
        if proc.poll() is not None:
            break
    raise TimeoutError(f"timed out waiting for: {pattern}")


def stop(proc):
    """Terminate QEMU cleanly, then force-kill if it does not exit."""
    if proc.poll() is None:
        proc.terminate()
        try:
            proc.wait(10)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()


def direct(args, run_dir):
    """Boot the ISO kernel/initrd with serial console and verify core tools."""
    work = run_dir / "extract"
    work.mkdir()
    for name in ("live/vmlinuz", "live/initrd.img"):
        subprocess.run(["bsdtar", "-xf", str(args.iso), "-C", str(work), name], check=True)
    accel = choose_accel(getattr(args, "accel", "auto"))
    cpu = qemu_cpu(accel)
    print(f"Direct acceleration: {accel} ({cpu})")
    log = (run_dir / "direct-serial.log").open("wb")
    proc = subprocess.Popen([
        QEMU, "-machine", "q35", "-accel", accel if accel == "kvm" else "tcg,thread=multi",
        "-cpu", cpu, "-m", "4096", "-smp", "4",
        "-kernel", str(work / "live/vmlinuz"), "-initrd", str(work / "live/initrd.img"),
        "-append", "boot=live components console=ttyS0", "-cdrom", str(args.iso),
        "-display", "none", "-serial", "stdio", "-monitor", "none", "-nic", "user,model=e1000",
    ], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    buf = ""
    try:
        buf, pos = wait_for(proc, log, buf, r"login:", args.boot_timeout)
        proc.stdin.write(b"user\n")
        proc.stdin.flush()
        buf, pos = wait_for(proc, log, buf, r"Password:", 30, pos)
        proc.stdin.write(b"live\n")
        proc.stdin.flush()
        buf, pos = wait_for(proc, log, buf, r"[$#] $", 60, pos)
        proc.stdin.write(b"stty -echo\n")
        proc.stdin.flush()
        buf, pos = wait_for(proc, log, buf, r"[$#] $", 30, pos)
        cmd = (
            "echo __AI_SMOKE_BEGIN__\nid\ngrep -E '^(PRETTY_NAME|VERSION_CODENAME)=' /etc/os-release\n"
            "uname -r\ncat /proc/cmdline\nfindmnt -n -o FSTYPE,SOURCE /\n"
            "mount | grep -E 'squashfs|overlay' || true\n"
            "export PATH=\"$PATH:/usr/sbin:/sbin\"\n"
            "for c in " + " ".join(TOOLS) + '; do command -v "$c" || echo "MISSING:$c"; done\n'
            "ip -br addr\n"
            "nmcli device status\n"
            "echo __AI_SMOKE_END__\n"
        )
        proc.stdin.write(cmd.encode())
        proc.stdin.flush()
        buf, _ = wait_for(proc, log, buf, r"(?:^|\r)__AI_SMOKE_END__\r?$", 240, pos)
        out = re.search(
            r"(?:^|\r)__AI_SMOKE_BEGIN__\r?\n(.*?)(?:^|\r)__AI_SMOKE_END__\r?$", buf, re.M | re.S
        ).group(1)
        checks = {
            "debian_trixie": "VERSION_CODENAME=trixie" in out,
            "live_cmdline": "boot=live" in out,
            "live_rootfs": "overlay" in out or "squashfs" in out,
            "all_core_tools": "MISSING:" not in out,
        }
        (run_dir / "direct-output.txt").write_text(out)
        return checks
    finally:
        stop(proc)
        log.close()
