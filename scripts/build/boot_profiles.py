#!/usr/bin/env python3
# Note: This code is purely AI-generated.
"""Boot menu modes, signed override profiles, and GRUB/UKI rendering helpers."""

import base64
import shlex
import subprocess

MODES = [
    ("ephemeral", "Ephemeral (default)", "ai.mode=ephemeral"),
    ("persistent", "Persistent (LUKS2 encrypted)", "ai.mode=persistent"),
    ("snapshot", "Snapshot (persistence read-only)", "ai.mode=snapshot"),
    ("rescue", "Rescue shell", "ai.mode=rescue systemd.unit=multi-user.target"),
    ("wipe", "Wipe persistence (explicit confirm)",
     "ai.mode=wipe systemd.unit=multi-user.target"),
]
OVERRIDES = [
    ("ipv6", "Enable IPv6 (this boot)", "ai.mode=ephemeral ai.ipv6=1"),
    ("mac-stable", "Stable MAC (this boot)", "ai.mode=ephemeral ai.mac=stable"),
    ("mac-permanent", "Permanent MAC (this boot)", "ai.mode=ephemeral ai.mac=permanent"),
]
SIGNABLE_PREFIXES = ("ai.ipv6=", "ai.mac=")


def default_args(text):
    """Extract base kernel arguments from the first /live/vmlinuz entry."""
    for raw in text.splitlines():
        stripped = raw.strip()
        if stripped.startswith(("linux ", "linuxefi ")) and "/live/vmlinuz" in stripped:
            args = shlex.split(stripped)[1:]
            kept = []
            for arg in args:
                if arg == "/live/vmlinuz":
                    continue
                if arg.startswith(("ai.", "dm-verity-enforce-", "dm-verity-root-hash=")):
                    continue
                kept.append(arg)
            return kept
    return ["boot=live", "components"]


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


def signed_override_args(cmdline, key, passphrase_file):
    """Return cmdline tokens with ai.sig.<name> signatures appended when signed."""
    args = cmdline.split()
    if not key:
        return args
    for token in list(args):
        if token.startswith(SIGNABLE_PREFIXES):
            name = token.split("=", 1)[0].removeprefix("ai.")
            args.append(f"ai.sig.{name}={sign_token(token, key, passphrase_file)}")
    return args


def build_profiles(base, root_hash=None, enforce_verity=False, key=None,
                   passphrase_file=None):
    """Return (id, title, kernel_arg_list) tuples for every boot profile."""
    common = list(base)
    if "boot=live" not in common:
        common = ["boot=live", "components", *common]
    if root_hash:
        common.append(f"dm-verity-root-hash=filesystem.squashfs:{root_hash}")
    if enforce_verity:
        common.append("dm-verity-enforce-roothash-signature")
    profiles = []
    for pid, title, cmdline in MODES:
        profiles.append((pid, title, [*common, *cmdline.split()]))
    for pid, title, cmdline in OVERRIDES:
        profiles.append((
            pid, title,
            [*common, *signed_override_args(cmdline, key, passphrase_file)],
        ))
    return profiles


def uki_name(pid):
    """Return the ISO-relative UKI path for one boot profile id."""
    return f"/EFI/Linux/ai-pendrive-{pid}.efi"


def grub_entry(title, pid):
    """Return GRUB menuentry lines that chainload the profile's signed UKI."""
    return [
        f'menuentry "AI Pendrive - {title}" {{',
        f"    chainloader {uki_name(pid)}",
        "}",
    ]
