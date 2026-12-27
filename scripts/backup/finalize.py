#!/usr/bin/env python3
# Note: This code is purely AI-generated.
# Finalize the chunked ai-pendrive-usb backup artifacts (manifest,
# restore script/docs, checksums) after external-volume + gdrive chunk verification,
# then upload the small text files (not the chunk .zst files) to gdrive-crypt.
import datetime
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys

S = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(S))
W = os.environ.get("AI_PENDRIVE_WORKDIR", os.path.join(ROOT, "tmp", "backup-work"))
EXTERNAL_MOUNT = os.environ.get("AI_PENDRIVE_EXTERNAL_MOUNT", "")
DEST = os.environ.get("AI_PENDRIVE_BACKUP_DEST",
    os.path.join(EXTERNAL_MOUNT, "backups", "ai-pendrive-usb") if EXTERNAL_MOUNT
    else os.path.join(ROOT, "out", "usb-backup"))
REMOTE = os.environ.get("AI_PENDRIVE_BACKUP_REMOTE", "gdrive-crypt:ai-pendrive/backups/ai-pendrive-usb")
CH_DIR = os.path.join(DEST, "chunks")
CHUNKS_TABLE = os.path.join(DEST, "chunks.sha256")
RAW_SIZE = int(os.environ.get("AI_PENDRIVE_RAW_BYTES", "0"))
CHUNK_BLOCKS = 256


def read_text(path):
    with open(path, "r", encoding="utf-8") as f:
        return f.read()


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def load_chunks():
    chunks = []
    for line in read_text(CHUNKS_TABLE).splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        n, rsha, zsha, rs, zs = line.split()
        fname = f"chunk-{n}.raw.zst"
        path = os.path.join(CH_DIR, fname)
        if not os.path.isfile(path):
            raise SystemExit(f"missing chunk file: {path}")
        if os.path.getsize(path) != int(zs):
            raise SystemExit(f"zst size mismatch for {fname}")
        chunks.append({
            "index": n,
            "file": f"chunks/{fname}",
            "raw_bytes": int(rs),
            "raw_sha256": rsha,
            "zst_bytes": int(zs),
            "zst_sha256": zsha,
        })
    if not chunks:
        raise SystemExit(f"empty chunk table: {CHUNKS_TABLE}")
    if sum(c["raw_bytes"] for c in chunks) != RAW_SIZE:
        raise SystemExit("chunk raw totals do not match RAW_SIZE")
    return chunks


def parse_verify_log(path, nchunks, comp_size):
    txt = read_text(path)
    if "VERIFY OK" not in txt:
        raise SystemExit(f"verification log incomplete/failed: {path}")
    m = re.search(
        r"VERIFY OK \((\w+) chunks: (\d+) chunks, raw (\d+) bytes, zst (\d+) bytes, raw sha256 ([0-9a-f]{64})\)",
        txt,
    )
    if not m:
        raise SystemExit(f"verification summary not found: {path}")
    kind, nc, raw_b, zst_b, rsha = m.group(1), int(m.group(2)), int(m.group(3)), int(m.group(4)), m.group(5)
    if nc != nchunks or raw_b != RAW_SIZE or zst_b != comp_size:
        raise SystemExit(f"{path}: summary mismatch nc={nc} raw={raw_b} zst={zst_b}")
    return {
        "chunks_ok": nc,
        "raw_bytes": raw_b,
        "compressed_bytes": zst_b,
        "raw_sha256": rsha,
        "verified_line": [ln for ln in txt.splitlines() if "VERIFY OK" in ln][-1],
        "verified_at": datetime.datetime.fromtimestamp(os.path.getmtime(path)).astimezone().isoformat(timespec="seconds"),
    }


def parse_isos():
    isos = []
    listing = read_text(os.path.join(W, "metadata", "p1-ventoy-exfat-listing.txt"))
    for line in listing.splitlines():
        parts = line.split(None, 6)
        if len(parts) < 7 or parts[0] != "f":
            continue
        size, mtime, relpath = int(parts[4]), parts[5], parts[6]
        if relpath.lower().endswith(".iso"):
            isos.append({
                "name": os.path.basename(relpath),
                "size_bytes": size,
                "mtime": mtime.split(".")[0],
            })
    isos.sort(key=lambda x: x["name"])
    return isos


def main():
    chunks = load_chunks()
    nchunks = len(chunks)
    comp_size = sum(c["zst_bytes"] for c in chunks)
    raw_sha = read_text(os.path.join(W, "raw-image.sha256")).strip().split()[0]
    assert re.fullmatch(r"[0-9a-f]{64}", raw_sha)

    vp = parse_verify_log(os.path.join(W, "verify-external volume.log"), nchunks, comp_size)
    vg = parse_verify_log(os.path.join(W, "verify-gdrive.log"), nchunks, comp_size)
    for name, v in (("external volume", vp), ("gdrive", vg)):
        assert v["raw_sha256"] == raw_sha, (name, v["raw_sha256"], raw_sha)

    isos = parse_isos()
    created = datetime.datetime.now().astimezone().isoformat(timespec="seconds")

    manifest = {
        "schema": 2,
        "backup": "ai-pendrive-usb",
        "created": created,
        "purpose": "Byte-exact whole-device backup of the attached 64 GB USB USB drive (Ventoy) for later exact restoration",
        "source_device": {
            "path_at_backup": "/dev/sdb",
            "model": "Sandisk 3.2Gen1",
            "usb_id": "0781:55b8",
            "serial": "04013d8b5b687e98aa0fb359875a8bdc56759dbc8a22c1a341fa35b278c9dca0cf65000000000000000000007640fbe5ff9b0718b8558107a4aed893",
            "transport": "USB 2.0 high-speed (480 Mbps, Qubes vhci_hcd/usb-storage)",
            "size_bytes": RAW_SIZE,
            "size_mib": 58674,
            "logical_sector_size": 512,
            "sector_count": 120164352,
        },
        "backup_format": {
            "type": "chunked zstd-compressed raw whole-disk image",
            "chunk_dir": "chunks",
            "chunk_naming": "chunk-<NNN>.raw.zst",
            "chunk_count": nchunks,
            "chunk_raw_bytes_target": CHUNK_BLOCKS * 2 * 1024 * 1024,
            "note": "Each chunk is an independently compressed zstd frame with its own compressed and decompressed sha256. Concatenating the decompressed chunks in index order reproduces the original /dev/sdb bytes exactly (MBR boot code + partition table + exFAT Ventoy partition + VTOYEFI FAT partition). Chunks are resumable on copy and upload.",
            "compression": "zstd -3 --check per chunk (independent Zstandard frames with XXH64 content checksum)",
            "raw_size_bytes": RAW_SIZE,
            "raw_sha256": raw_sha,
            "compressed_total_bytes": comp_size,
            "chunks": chunks,
            "decompress_restore_pipeline": "cat chunks/chunk-*.raw.zst | zstd -dc | dd of=/dev/sdX bs=4M conv=fsync iflag=fullblock status=progress",
        },
        "partitioning": {
            "label": "dos",
            "disk_identifier": "0x8538952f",
            "partitions": [
                {
                    "index": 1, "bootable": True, "start_sector": 2048, "end_sector": 120098815,
                    "sectors": 120096768, "size_bytes": 120096768 * 512, "type_id": "0x07",
                    "type": "HPFS/NTFS/exFAT", "filesystem": "exfat", "label": "Ventoy",
                    "uuid": "19D1-E4D0", "partuuid": "8538952f-01",
                },
                {
                    "index": 2, "bootable": False, "start_sector": 120098816, "end_sector": 120164351,
                    "sectors": 65536, "size_bytes": 65536 * 512, "type_id": "0xef",
                    "type": "EFI (FAT-12/16/32)", "filesystem": "vfat (FAT16)", "label": "VTOYEFI",
                    "uuid": "626B-4255", "partuuid": "8538952f-02",
                },
            ],
        },
        "contents_summary": {
            "filesystem_check": "exFAT clean: 78 directories, 18 files (fsck.exfat -n)",
            "isos": isos,
            "iso_total_bytes": sum(i["size_bytes"] for i in isos),
            "raw_listings": [
                "metadata/p1-ventoy-exfat-listing.txt",
                "metadata/p2-VTOYEFI-listing.txt",
            ],
        },
        "locations": {
            "my_external volume": {
                "mount": "$EXTERNAL_MOUNT",
                "relative_dir": "backups/ai-pendrive-usb",
                "chunks_dir": "chunks",
                "chunk_count": nchunks,
                "compressed_total_bytes": comp_size,
            },
            "gdrive_crypt": {
                "remote": "gdrive-crypt:",
                "folder": "ai-pendrive-usb",
                "chunks_path": "ai-pendrive-usb/chunks",
                "chunk_count": nchunks,
            },
        },
        "verification": {
            "external volume_copy": {"chunks_readback_verified": True, **vp},
            "gdrive_crypt_copy": {"download_readback_verified": True, **vg},
        },
        "restore": {
            "script": "restore.sh",
            "verify_only_external volume": "./restore.sh --verify-only --local",
            "verify_only_gdrive": "./restore.sh --verify-only --gdrive",
            "restore_from_external": "cd \"$EXTERNAL_MOUNT/backups/ai-pendrive-usb\" && ./restore.sh /dev/sdX",
            "restore_from_gdrive": "./restore.sh /dev/sdX --gdrive",
            "recommended_target_check": "lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN (target must be the WHOLE disk /dev/sdX, not a partition)",
        },
    }

    table_lines = read_text(CHUNKS_TABLE).strip()
    tpl = read_text(os.path.join(S, "restore-chunks.sh.tpl"))
    repl = {
        "__RAW_SIZE__": str(RAW_SIZE),
        "__RAW_BLOCKS_2M__": str((RAW_SIZE + 2 * 1024 * 1024 - 1) // (2 * 1024 * 1024)),
        "__RAW_SHA__": raw_sha,
        "__COMP_SIZE__": str(comp_size),
        "__NCHUNKS__": str(nchunks),
        "__REMOTE_ROOT__": REMOTE,
        "__CHUNK_TABLE__": table_lines,
    }
    for k, v in repl.items():
        tpl = tpl.replace(k, v)
    leftover = re.findall(r"__[A-Z0-9_]+__", tpl)
    assert not leftover, f"unreplaced placeholders: {leftover}"
    restore_path = os.path.join(DEST, "restore.sh")
    with open(restore_path, "w", encoding="utf-8") as f:
        f.write(tpl)
    os.chmod(restore_path, 0o755)

    with open(os.path.join(DEST, "raw-image.sha256"), "w", encoding="utf-8") as f:
        f.write(f"{raw_sha}  ai-pendrive-usb.img\n")
    with open(os.path.join(DEST, "raw-image.size"), "w", encoding="utf-8") as f:
        f.write(f"{RAW_SIZE}\n")

    iso_lines = "\n".join(
        f"| `{i['name']}` | {i['size_bytes']:,} | {i['mtime']} |" for i in isos
    )
    restore_md = f"""> **Note:** All documentation and code in this project are purely AI-generated.

# source USB — Chunked Whole-Disk Backup & Restore

Created: {created}
Source: source USB drive (whole-disk raw image).

## Backup format

Byte-exact **raw whole-disk image**, split into {nchunks} independently zstd-compressed chunks (`chunks/chunk-NNN.raw.zst`, 512 MiB raw each, last chunk smaller). Every chunk carries its own compressed + decompressed SHA-256, so an interrupted copy or upload resumes at the first missing/incomplete chunk instead of restarting from byte 0.

| Property | Value |
|---|---|
| Raw (decompressed) size | {RAW_SIZE:,} bytes (compressed image) |
| Raw SHA-256 | `{raw_sha}` |
| Chunks | {nchunks} (`chunks/chunk-000.raw.zst` … `chunk-{nchunks - 1:03d}.raw.zst`) |
| Compressed total size | {comp_size:,} bytes ({comp_size / 1024**3:.2f} GiB) |
| Compression | `zstd -3 --check` per chunk (independent frames with XXH64 checksum) |
| Chunk manifest | `chunks.sha256` (index, raw sha256, zst sha256, raw bytes, zst bytes) |

The chunks contain the MBR/Ventoy boot code, DOS partition table, partition 1 (exFAT, label `Ventoy`, UUID `19D1-E4D0`, partition UUID `8538952f-01`) and partition 2 (FAT16, label `VTOYEFI`, UUID `626B-4255`, partition UUID `8538952f-02`). Decompressing all chunks in order reproduces the original 61,524,148,224 bytes exactly.

## Where the backup is stored

1. **external volume** (NTFS): `$EXTERNAL_MOUNT/backups/ai-pendrive-usb/`
   - `chunks/` ({nchunks} × `chunk-NNN.raw.zst` + per-chunk `.sha256`/`.size` sidecars)
   - `chunks.sha256`, `raw-image.sha256`, `raw-image.size`
   - `restore.sh`, `RESTORE.md`, `manifest.json`, `MANIFEST.sha256`
   - `metadata/` (device/partition metadata, file listings, verification logs)
2. **Encrypted Google Drive**: `gdrive-crypt:ai-pendrive/backups/ai-pendrive-usb/`
   - `chunks/` (same {nchunks} chunk files)
   - `restore.sh`, `RESTORE.md`, `manifest.json`, `MANIFEST.sha256`, `chunks.sha256`, `raw-image.sha256`, `raw-image.size`, `metadata/`.

Both copies were read back from their storage and verified chunk-by-chunk plus global raw SHA-256.

## What was on the drive

| ISO | Size (bytes) | Mtime |
|---|---:|---|
{iso_lines}

Other content: android/phone directory skeleton, empty `.Trash-1000/files/...`, Windows `System Volume Information`, and the Ventoy `VTOYEFI` boot partition. Full listings are in `metadata/`. The exFAT filesystem was clean (`fsck.exfat -n`: 78 directories, 18 files).

## Restore using `restore.sh` (recommended)

The script checks that the target is an unmounted **whole-disk** block device of sufficient size, streams the chunks through zstd while hashing the decompressed result, and does not stage 57 GB locally.

**From external volume** (run from the backup folder; auto-detects the sibling `chunks/`):

```bash
cd "$EXTERNAL_MOUNT/backups/ai-pendrive-usb"
lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN      # identify the target whole disk, e.g. /dev/sdX
./restore.sh /dev/sdX --local
./restore.sh /dev/sdX --local --readback  # optionally verify written device (+~1 hour USB 2.0)
```

**From `gdrive-crypt`** (streaming via `rclone cat`, no local storage):

```bash
rclone copyto gdrive-crypt:ai-pendrive/backups/ai-pendrive-usb/restore.sh ./restore.sh
chmod +x ./restore.sh
lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN
./restore.sh /dev/sdX --gdrive
```

**Verify archives without writing a device:**

```bash
./restore.sh --verify-only --local      # from the external volume backup folder
./restore.sh --verify-only --gdrive     # streams and checks the Google Drive copy
```

Notes:
- Target must be the **whole disk** (e.g. `/dev/sdb`), never a partition (`/dev/sdb1`).
- Unmount all partitions of the target first; the script refuses if any are mounted.
- The script asks you to type `YES` unless `--yes` is passed.
- A larger whole disk also works; only the first 61,524,148,224 bytes are written.

## Manual restore (equivalent commands)

```bash
# From external volume:
cat "$EXTERNAL_MOUNT/backups/ai-pendrive-usb"/chunks/chunk-*.raw.zst \\
  | zstd -dc | sudo dd of=/dev/sdX bs=4M conv=fsync iflag=fullblock status=progress

# Directly from encrypted Google Drive (no local storage):
{{ for n in $(seq -w 0 {nchunks - 1}); do rclone cat "gdrive-crypt:ai-pendrive/backups/ai-pendrive-usb/chunks/chunk-$n.raw.zst"; done; }} \\
  | zstd -dc | sudo dd of=/dev/sdX bs=4M conv=fsync iflag=fullblock status=progress
```

Verify the restored device on disk:

```bash
sudo dd if=/dev/sdX bs=2M count=__RAW_BLOCKS_2M__ iflag=direct status=progress | sha256sum
# must print: {raw_sha}  -
```

Verify backup checksums:

```bash
cd "$EXTERNAL_MOUNT/backups/ai-pendrive-usb"
sha256sum -c chunks.sha256   # per-chunk table (format: index raw_sha zst_sha raw_bytes zst_bytes)
./restore.sh --verify-only --local   # full stream verification incl. global raw sha256
```

To reconstruct a standalone raw image file (needs 57.3 GB free):

```bash
cat chunks/chunk-*.raw.zst | zstd -dc > ai-pendrive-usb.img
```

## Data safety / notes

- Do not write the image to a mounted device or to a partition.
- Compression reduced 57.3 GiB to {comp_size / 1024**3:.2f} GiB because the exFAT partition had ~43 GiB free (mostly zero blocks) while the 7 ISOs (~{sum(i['size_bytes'] for i in isos) / 1024**3:.1f} GiB) are largely incompressible. The raw SHA-256 above is the authoritative integrity check.
"""
    with open(os.path.join(DEST, "RESTORE.md"), "w", encoding="utf-8") as f:
        f.write(restore_md)

    with open(os.path.join(DEST, "manifest.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2)
        f.write("\n")

    meta_dir = os.path.join(DEST, "metadata")
    os.makedirs(meta_dir, exist_ok=True)
    for name in ("copy.log", "upload.log", "verify-external volume.log", "verify-gdrive.log",
                 "upload-rclone.log", "dd-chunk.stderr"):
        src = os.path.join(W, name)
        if os.path.isfile(src):
            shutil.copy2(src, os.path.join(meta_dir, name))
    with open(os.path.join(meta_dir, "contents-summary.txt"), "w", encoding="utf-8") as f:
        f.write("source USB contents (inspected read-only)\n")
        f.write(f"Source whole-disk size: {RAW_SIZE} bytes\n")
        f.write("fsck.exfat -n /dev/sdb1: clean, directories 78, files 18\n\n")
        f.write("ISOs on Ventoy exFAT partition:\n")
        for i in isos:
            f.write(f"  {i['size_bytes']:>12}  {i['mtime']}  {i['name']}\n")
        f.write(f"  ISO total: {sum(i['size_bytes'] for i in isos)} bytes\n")

    # MANIFEST.sha256 over all small files (chunk .zst files covered by chunks.sha256)
    small = []
    for root, dirs, files in os.walk(DEST):
        dirs.sort()
        for fn in sorted(files):
            full = os.path.join(root, fn)
            rel = os.path.relpath(full, DEST)
            if rel == "MANIFEST.sha256" or rel.startswith("chunks/"):
                continue
            small.append(rel)
    small.sort()
    lines = [f"{sha256_file(os.path.join(DEST, rel))}  {rel}" for rel in small]
    with open(os.path.join(DEST, "MANIFEST.sha256"), "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")

    upload_files = small + ["MANIFEST.sha256"]
    for rel in upload_files:
        remote_path = f"{REMOTE}/{rel}"
        src = os.path.join(DEST, rel)
        r = subprocess.run(["rclone", "copyto", src, remote_path], capture_output=True, text=True)
        if r.returncode != 0:
            raise SystemExit(f"rclone copyto failed for {rel}: {r.stderr}")
    print(f"FINALIZED: {len(upload_files)} small files uploaded; manifest created {created}")
    print("small files:", ", ".join(upload_files))


if __name__ == "__main__":
    main()
