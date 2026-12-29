#!/usr/bin/env python3
"""QEMU smoke-test harness for the ai-pendrive live ISO."""
# Note: This code is purely AI-generated.
import argparse
import hashlib
import sys
from datetime import datetime, timezone
from pathlib import Path

from qemu_serial_smoke import choose_accel, direct
from qemu_uefi_smoke import uefi


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--iso", type=Path, default=Path("out/ai-pendrive-0.1.0-core-amd64.iso"))
    parser.add_argument("--profile", default="core")
    parser.add_argument("--mode", choices=("direct", "uefi", "all"), default="direct")
    parser.add_argument("--sha256", help="optional expected ISO SHA-256")
    parser.add_argument("--boot-timeout", type=int, default=420)
    parser.add_argument("--uefi-wait", type=int, default=420)
    parser.add_argument("--accel", choices=("auto", "kvm", "tcg"), default="auto")
    args = parser.parse_args()
    if not args.iso.is_file():
        sys.exit(f"ISO not found: {args.iso}")
    args.accel = choose_accel(args.accel)
    print(f"Selected acceleration: {args.accel}")
    if args.sha256:
        digest = hashlib.sha256(args.iso.read_bytes()).hexdigest()
        if digest.lower() != args.sha256.lower():
            sys.exit(f"SHA-256 mismatch: {digest}")
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    run_dir = Path("logs/run") / f"qemu-smoke-{stamp}"
    run_dir.mkdir(parents=True, exist_ok=True)
    result = {"iso": str(args.iso), "run_dir": str(run_dir), "profile": args.profile}
    if args.mode in ("direct", "all"):
        result["direct"] = direct(args, run_dir)
    if args.mode in ("uefi", "all"):
        result["uefi"] = uefi(args, run_dir)
    print(result)
    if args.mode in ("direct", "all") and not all(result["direct"].values()):
        output_file = run_dir / "direct-output.txt"
        if output_file.is_file():
            print("--- direct-output.txt ---")
            print(output_file.read_text(encoding="utf-8", errors="replace"))
            print("--- end direct-output.txt ---")
        sys.exit(1)
    if args.mode in ("uefi", "all") and not any(s["nonblank"] for s in result["uefi"]["screenshots"]):
        sys.exit(1)


if __name__ == "__main__":
    main()
