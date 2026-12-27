#!/usr/bin/env python3
# Note: This code is purely AI-generated.
# Fill restore.sh template with verified constants from the compressed image.
import os
import sys

S = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(S))
W = os.environ.get("AI_PENDRIVE_WORKDIR", os.path.join(ROOT, "tmp", "backup-work"))
EXTERNAL_MOUNT = os.environ.get("AI_PENDRIVE_EXTERNAL_MOUNT", "")
DEST = os.environ.get("AI_PENDRIVE_BACKUP_DEST",
    os.path.join(EXTERNAL_MOUNT, "backups", "ai-pendrive-usb") if EXTERNAL_MOUNT
    else os.path.join(ROOT, "out", "usb-backup"))
REMOTE = os.environ.get("AI_PENDRIVE_BACKUP_REMOTE", "gdrive-crypt:ai-pendrive/backups/ai-pendrive-usb")
IMG = os.path.join(DEST, "ai-pendrive-usb.img.zst")

raw_sha = open(os.path.join(W, "raw-image.sha256")).read().split()[0]
comp_sha = open(os.path.join(W, "img-zst.sha256")).read().split()[0]
comp_size = os.path.getsize(IMG)
tpl = open(os.path.join(S, "restore.sh.tpl")).read()
repl = {
    "__RAW_SIZE__": os.environ.get("AI_PENDRIVE_RAW_BYTES", "0"),
    "__RAW_BLOCKS_2M__": str((int(os.environ.get("AI_PENDRIVE_RAW_BYTES", "0")) + 2 * 1024 * 1024 - 1) // (2 * 1024 * 1024)),
    "__RAW_SHA__": raw_sha,
    "__COMP_SIZE__": str(comp_size),
    "__COMP_SHA__": comp_sha,
    "__REMOTE_ROOT__": REMOTE,
}
for k, v in repl.items():
    tpl = tpl.replace(k, v)
out = os.path.join(DEST, "restore.sh")
with open(out, "w") as f:
    f.write(tpl)
os.chmod(out, 0o755)
print("wrote", out, "comp_size", comp_size, "raw_sha", raw_sha, "comp_sha", comp_sha)
