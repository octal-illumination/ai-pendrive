#!/usr/bin/env python3
# Note: This code is purely AI-generated.
"""Offline regression checks for QEMU direct serial evaluation."""

import base64
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from qemu_direct_checks import _block, build_command, evaluate  # noqa: E402
from qemu_serial_smoke import script_setup_commands  # noqa: E402


def main():
    sample = (
        "__AIRGAP_BEGIN__\r\nlo               DOWN\r\n__AIRGAP_END__\r\n"
        "__PERSIST_BEGIN__\r\nFORMAT_RC:0\r\nUNLOCK_RC:0\r\n"
        "status=unlocked\r\nLOCK_RC:0\r\n__PERSIST_END__\r\n"
    )
    assert "lo " in _block(sample, "AIRGAP")
    assert "status=unlocked" in _block(sample, "PERSIST")
    checks = evaluate(sample, "core")
    assert checks["airgap_isolated"] is True
    assert checks["persistence_luks_btrfs"] is True
    command = build_command("core")
    for marker in (
        "__AIRGAP_BEGIN__", "__AIRGAP_END__",
        "__PERSIST_BEGIN__", "__PERSIST_END__",
    ):
        assert marker in command, marker
    setup = script_setup_commands(command)
    assert all(len(line) < 1024 for line in setup), "canonical tty line too long"
    encoded = "".join(
        re.match(r"printf '%s' '([^']+)'", line).group(1)
        for line in setup
        if line.startswith("printf '%s' '")
    )
    assert base64.b64decode(encoded).decode("utf-8") == command
    print("QEMU direct check evaluation tests passed")


if __name__ == "__main__":
    main()
