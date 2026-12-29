#!/usr/bin/env python3
"""Direct-kernel QEMU serial smoke test for the ai-pendrive live rootfs."""
# Note: This code is purely AI-generated.
import os
import re
import select
import subprocess
import time
from pathlib import Path

from qemu_direct_checks import build_command, evaluate

QEMU = "qemu-system-x86_64"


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
    """Boot the ISO kernel/initrd with serial console and verify tools/security."""
    work = run_dir / "extract"
    work.mkdir()
    for name in ("live/vmlinuz", "live/initrd.img"):
        subprocess.run(["bsdtar", "-xf", str(args.iso), "-C", str(work), name], check=True)
    persist = run_dir / "persist.img"
    with persist.open("wb") as fh:
        fh.truncate(1024 ** 3)
    accel = choose_accel(getattr(args, "accel", "auto"))
    cpu = qemu_cpu(accel)
    print(f"Direct acceleration: {accel} ({cpu})")
    log = (run_dir / "direct-serial.log").open("wb")
    proc = subprocess.Popen([
        QEMU, "-machine", "q35", "-accel", accel if accel == "kvm" else "tcg,thread=multi",
        "-cpu", cpu, "-m", "4096", "-smp", "4",
        "-kernel", str(work / "live/vmlinuz"), "-initrd", str(work / "live/initrd.img"),
        "-append", "boot=live components console=ttyS0", "-cdrom", str(args.iso),
        "-drive", f"if=virtio,format=raw,file={persist}",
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
        # Send one line at a time: sudo may flush the tty input queue, which
        # would discard any trailing commands buffered in a single burst.
        lines = build_command(getattr(args, "profile", "core")).splitlines()
        for line in lines[:-1]:
            proc.stdin.write(line.encode() + b"\n")
            proc.stdin.flush()
            buf, pos = wait_for(proc, log, buf, r"[$#] $", 180, pos)
        proc.stdin.write(lines[-1].encode() + b"\n")
        proc.stdin.flush()
        buf, _ = wait_for(proc, log, buf, r"(?:^|\r)__AI_SMOKE_END__\r?$", 420, pos)
        out = re.search(
            r"(?:^|\r)__AI_SMOKE_BEGIN__\r?\n(.*?)(?:^|\r)__AI_SMOKE_END__\r?$", buf, re.M | re.S
        ).group(1)
        checks = evaluate(out, getattr(args, "profile", "core"))
        (run_dir / "direct-output.txt").write_text(out)
        return checks
    finally:
        stop(proc)
        log.close()
