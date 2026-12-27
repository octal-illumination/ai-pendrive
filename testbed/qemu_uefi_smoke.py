#!/usr/bin/env python3
"""UEFI/OVMF QEMU boot check for the ai-pendrive ISO with screenshot capture."""
# Note: This code is purely AI-generated.
import os
import shutil
import socket
import subprocess
import time
from pathlib import Path

from PIL import Image

from qemu_serial_smoke import QEMU, choose_accel, qemu_cpu, stop

OVMF_PAIRS = [
    ("/usr/share/OVMF/OVMF_CODE_4M.fd", "/usr/share/OVMF/OVMF_VARS_4M.fd"),
    ("/usr/share/OVMF/OVMF_CODE.fd", "/usr/share/OVMF/OVMF_VARS.fd"),
    ("/usr/share/edk2/ovmf/OVMF_CODE.fd", "/usr/share/edk2/ovmf/OVMF_VARS.fd"),
    ("/usr/share/edk2/x64/OVMF_CODE.4m.fd", "/usr/share/edk2/x64/OVMF_VARS.4m.fd"),
    ("/opt/homebrew/share/qemu/edk2-x86_64-code.fd",
     "/opt/homebrew/share/qemu/edk2-i386-vars.fd"),
]


def find_ovmf():
    """Return matching OVMF code/vars firmware paths."""
    code = os.environ.get("AI_PENDRIVE_OVMF_CODE")
    vars_file = os.environ.get("AI_PENDRIVE_OVMF_VARS")
    pairs = ([(code, vars_file)] if code and vars_file else []) + OVMF_PAIRS
    for code_path, vars_path in pairs:
        if code_path and vars_path and Path(code_path).is_file() and Path(vars_path).is_file():
            return code_path, vars_path
    raise FileNotFoundError("OVMF firmware not found (set AI_PENDRIVE_OVMF_CODE/VARS)")


def monitor(sock, command):
    """Send one HMP command and wait for the next QEMU monitor prompt."""
    sock.sendall((command + "\n").encode())
    data = b""
    sock.settimeout(2)
    deadline = time.time() + 8
    while time.time() < deadline:
        try:
            chunk = sock.recv(4096)
        except socket.timeout:
            break
        if not chunk:
            break
        data += chunk
        if b"(qemu)" in data:
            break


def capture_screenshot(sock, run_dir, second):
    """Request a screendump, wait for QEMU to finish writing it, then save PNG."""
    ppm = run_dir / f"uefi-{second:03d}.ppm"
    ppm.unlink(missing_ok=True)
    monitor(sock, f"screendump {ppm}")
    deadline = time.monotonic() + 10
    while time.monotonic() < deadline:
        if ppm.exists() and ppm.stat().st_size > 0:
            try:
                img = Image.open(ppm)
                img.load()
            except (OSError, ValueError):
                time.sleep(0.1)
                continue
            png = ppm.with_suffix(".png")
            img.save(png)
            lo, hi = img.convert("L").getextrema()
            ppm.unlink(missing_ok=True)
            return {"file": png.name, "nonblank": hi - lo > 20}
        time.sleep(0.1)
    return None


def uefi(args, run_dir):
    """Boot the ISO through OVMF and capture screenshots at 60s intervals."""
    ovmf_code, ovmf_vars_src = find_ovmf()
    accel = choose_accel(getattr(args, "accel", "auto"))
    cpu = qemu_cpu(accel)
    print(f"UEFI acceleration: {accel} ({cpu}); firmware: {ovmf_code}")
    ovmf_vars = run_dir / "OVMF_VARS.fd"
    shutil.copyfile(ovmf_vars_src, ovmf_vars)
    os.chmod(ovmf_vars, 0o600)
    sock_path = run_dir / "monitor.sock"
    qemu_log = (run_dir / "uefi-qemu.log").open("w")
    proc = subprocess.Popen([
        QEMU, "-machine", "q35", "-accel", accel if accel == "kvm" else "tcg,thread=multi",
        "-cpu", cpu, "-m", "4096", "-smp", "4",
        "-drive", f"if=pflash,format=raw,readonly=on,file={ovmf_code}",
        "-drive", f"if=pflash,format=raw,file={ovmf_vars}", "-cdrom", str(args.iso),
        "-boot", "d", "-nic", "user,model=e1000", "-vga", "std", "-display", "none",
        "-serial", f"file:{run_dir / 'uefi-serial.log'}",
        "-monitor", f"unix:{sock_path},server,nowait", "-no-reboot",
    ], stdout=qemu_log, stderr=subprocess.STDOUT)
    shots = []
    try:
        sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        for _ in range(100):
            if sock_path.exists():
                try:
                    sock.connect(str(sock_path))
                    break
                except OSError:
                    pass
            time.sleep(0.2)
        else:
            raise RuntimeError("QEMU monitor socket did not appear")
        for _ in range(6):
            time.sleep(5)
            monitor(sock, "sendkey ret")
        for second in range(60, args.uefi_wait + 1, 60):
            time.sleep(60)
            if proc.poll() is not None:
                break
            shot = capture_screenshot(sock, run_dir, second)
            if shot is not None:
                shots.append(shot)
        alive_before_quit = proc.poll() is None
        monitor(sock, "quit")
        stop(proc)
        sock.close()
        return {"alive_before_quit": alive_before_quit, "screenshots": shots}
    finally:
        stop(proc)
        qemu_log.close()
