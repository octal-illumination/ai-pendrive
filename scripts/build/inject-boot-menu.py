#!/usr/bin/env python3
# Note: This code is purely AI-generated.
"""Build per-profile UKIs and inject signed-mode boot entries into GRUB configs."""

import json
import pathlib
import subprocess
import sys
import tempfile

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from boot_profiles import build_profiles, default_args, grub_entry  # noqa: E402

HERE = pathlib.Path(__file__).resolve().parent


def build_ukis(stage, profiles):
    """Build all UKIs into stage/EFI/Linux using make-uki.sh."""
    linux = stage / "live/vmlinuz"
    initrd = stage / "live/initrd.img"
    if not linux.is_file() or not initrd.is_file():
        raise SystemExit(f"missing kernel/initrd under {stage}/live")
    uki_dir = stage / "EFI/Linux"
    uki_dir.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile("w", suffix=".os-release", delete=False) as osrel:
        osrel.write(
            'NAME="AI Pendrive"\nID=debian\nVERSION_CODENAME=trixie\n'
            'PRETTY_NAME="AI Pendrive live (Debian 13)"\n'
        )
        osrel_path = pathlib.Path(osrel.name)
    try:
        for pid, _title, args in profiles:
            out = uki_dir / f"ai-pendrive-{pid}.efi"
            cmd = [
                "bash", str(HERE / "make-uki.sh"),
                "--linux", str(linux), "--initrd", str(initrd),
                "--cmdline", " ".join(args), "--out", str(out),
                "--os-release", str(osrel_path),
            ]
            subprocess.run(cmd, check=True)
    finally:
        osrel_path.unlink(missing_ok=True)


def inject_grub(stage, block):
    """Insert the UKI menu block into staged GRUB configs (idempotent)."""
    changed = []
    for cfg in stage.rglob("grub.cfg"):
        text = cfg.read_text(encoding="utf-8")
        if 'menuentry "AI Pendrive - ' in text:
            continue
        lines = text.splitlines()
        insert_at = next(
            (i for i, line in enumerate(lines) if line.startswith("menuentry ")),
            None,
        )
        if insert_at is None:
            lines.extend(block)
        else:
            lines[insert_at:insert_at] = block
        cfg.write_text("\n".join(lines) + "\n", encoding="utf-8")
        changed.append(str(cfg))
    return changed


def main():
    args = sys.argv[1:]
    stage = None
    key = None
    passphrase_file = None
    root_hash = ""
    enforce_verity = False
    while args:
        opt = args.pop(0)
        if opt == "--key":
            key = args.pop(0)
        elif opt == "--passphrase-file":
            passphrase_file = args.pop(0)
        elif opt == "--root-hash":
            root_hash = args.pop(0)
        elif opt == "--enforce-verity":
            enforce_verity = True
        elif stage is None and not opt.startswith("-"):
            stage = opt
        else:
            raise SystemExit(f"unknown argument: {opt}")
    if stage is None:
        raise SystemExit(
            "usage: inject-boot-menu.py <iso-stage-dir> [--root-hash HASH] "
            "[--enforce-verity] [--key KEY] [--passphrase-file FILE]"
        )
    stage_path = pathlib.Path(stage)
    cfgs = list(stage_path.rglob("grub.cfg"))
    base = ["boot=live", "components"]
    for cfg in cfgs:
        try:
            found = default_args(cfg.read_text(encoding="utf-8"))
        except (OSError, UnicodeDecodeError):
            continue
        if "boot=live" in found:
            base = found
            break
    profiles = build_profiles(
        base, root_hash=root_hash or None, enforce_verity=enforce_verity,
        key=key, passphrase_file=passphrase_file,
    )
    build_ukis(stage_path, profiles)
    block = []
    for pid, title, _args in profiles:
        block.extend(grub_entry(title, pid))
    changed = inject_grub(stage_path, block)
    manifest = {
        "note": "All documentation and code in this project are purely AI-generated.",
        "schema": 1,
        "verity_enforced": enforce_verity,
        "profiles": [
            {
                "id": pid, "title": title, "cmdline": " ".join(args),
                "uki": f"/EFI/Linux/ai-pendrive-{pid}.efi",
            }
            for pid, title, args in profiles
        ],
    }
    (stage_path / "live/boot-menu.json").write_text(
        json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    print(f"built {len(profiles)} UKIs; injected boot menu into {len(changed)} grub.cfg file(s)")


if __name__ == "__main__":
    main()
