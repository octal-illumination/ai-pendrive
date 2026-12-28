#!/usr/bin/env python3
# Note: This code is purely AI-generated.
"""Inject AI Pendrive boot-mode and signed-override menu entries into GRUB configs."""

import pathlib
import shlex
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


def inject(path):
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
        block.extend(entry(title, [*base, *cmdline.split()]))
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
    if len(sys.argv) < 2:
        raise SystemExit("usage: inject-boot-menu.py <iso-stage-dir>")
    stage = pathlib.Path(sys.argv[1])
    changed = []
    for cfg in stage.rglob("*.cfg"):
        if cfg.name != "grub.cfg":
            continue
        try:
            if inject(cfg):
                changed.append(str(cfg))
        except (OSError, UnicodeDecodeError):
            continue
    print(f"injected boot menu into {len(changed)} grub.cfg file(s)")


if __name__ == "__main__":
    main()
