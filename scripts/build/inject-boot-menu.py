#!/usr/bin/env python3
# Note: This code is purely AI-generated.
"""Inject AI Pendrive boot-mode and signed-override menu entries into GRUB configs."""

import base64
import pathlib
import shlex
import subprocess
import sys

MODES = [
    ("Ephemeral (default)", "ai.mode=ephemeral", ""),
    ("Persistent (LUKS2 encrypted)", "ai.mode=persistent", ""),
    ("Snapshot (persistence read-only)", "ai.mode=snapshot", ""),
    ("Rescue shell", "ai.mode=rescue systemd.unit=multi-user.target", ""),
    ("Wipe persistence (explicit confirm)", "ai.mode=wipe systemd.unit=multi-user.target", ""),
]
OVERRIDES = [
    ("Enable IPv6 (this boot)", "ai.mode=ephemeral ai.ipv6=1"),
    ("Stable MAC (this boot)", "ai.mode=ephemeral ai.mac=stable"),
    ("Permanent MAC (this boot)", "ai.mode=ephemeral ai.mac=permanent"),
]
SIGNABLE_PREFIXES = ("ai.ipv6=", "ai.mac=")


def sign_token(token, key, passphrase_file=None):
    """Return base64url RSA/SHA-256 signature for one signed override token."""
    cmd = ["openssl", "dgst", "-sha256", "-sign", key]
    if passphrase_file:
        cmd += ["-passin", f"file:{passphrase_file}"]
    proc = subprocess.run(
        cmd, input=token.encode("utf-8"), stdout=subprocess.PIPE,
        stderr=subprocess.PIPE, check=False,
    )
    if proc.returncode != 0 or not proc.stdout:
        raise SystemExit(
            f"failed to sign boot override token {token!r}: "
            f"{proc.stderr.decode('utf-8', 'replace').strip()}"
        )
    return base64.urlsafe_b64encode(proc.stdout).decode("ascii").rstrip("=")


def default_args(text):
    """Extract base kernel arguments from the first /live/vmlinuz entry."""
    for raw in text.splitlines():
        stripped = raw.strip()
        if stripped.startswith(("linux ", "linuxefi ")) and "/live/vmlinuz" in stripped:
            args = shlex.split(stripped)[1:]
            kept = []
            for arg in args:
                if arg == "/live/vmlinuz" or arg.startswith(("ai.", "dm-verity-enforce-")):
                    continue
                kept.append(arg)
            return kept
    return ["boot=live", "components"]


def entry(title, args):
    return [
        f'menuentry "AI Pendrive - {title}" {{',
        "    linux /live/vmlinuz " + " ".join(args),
        "    initrd /live/initrd.img",
        "}",
    ]


def signed_override_args(cmdline, key, passphrase_file):
    args = cmdline.split()
    if not key:
        return args
    for token in list(args):
        if token.startswith(SIGNABLE_PREFIXES):
            name = token.split("=", 1)[0].removeprefix("ai.")
            sig = sign_token(token, key, passphrase_file)
            args.append(f"ai.sig.{name}={sig}")
    return args


def inject(path, key=None, passphrase_file=None):
    text = path.read_text(encoding="utf-8")
    if 'AI Pendrive - Ephemeral' in text:
        return False
    base = default_args(text)
    if "boot=live" not in base:
        base = ["boot=live", "components", *base]
    block = []
    for title, cmdline, _ in MODES:
        block.extend(entry(title, [*base, *cmdline.split()]))
    for title, cmdline in OVERRIDES:
        block.extend(entry(title, [*base, *signed_override_args(cmdline, key, passphrase_file)]))
    lines = text.splitlines()
    insert_at = None
    for i, line in enumerate(lines):
        if line.startswith("menuentry "):
            insert_at = i
            break
    if insert_at is None:
        lines.extend(block)
    else:
        lines[insert_at:insert_at] = block
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return True


def main():
    args = sys.argv[1:]
    stage = None
    key = None
    passphrase_file = None
    while args:
        opt = args.pop(0)
        if opt == "--key":
            key = args.pop(0)
        elif opt == "--passphrase-file":
            passphrase_file = args.pop(0)
        elif stage is None and not opt.startswith("-"):
            stage = opt
        else:
            raise SystemExit(f"unknown argument: {opt}")
    if stage is None:
        raise SystemExit(
            "usage: inject-boot-menu.py <iso-stage-dir> "
            "[--key KEY] [--passphrase-file FILE]"
        )
    stage_path = pathlib.Path(stage)
    changed = []
    for cfg in stage_path.rglob("*.cfg"):
        if cfg.name != "grub.cfg":
            continue
        try:
            if inject(cfg, key, passphrase_file):
                changed.append(str(cfg))
        except (OSError, UnicodeDecodeError):
            continue
    print(f"injected boot menu into {len(changed)} grub.cfg file(s)")


if __name__ == "__main__":
    main()
