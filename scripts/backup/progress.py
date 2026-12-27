#!/usr/bin/env python3
# Note: This code is purely AI-generated.
"""Live progress dashboard for the chunked source USB Ventoy backup.

Two independent destination sections:
  PASSPORT      (local external volume backup folder)  chunk copy/compress + verify
  GDRIVE-CRYPT  (rclone remote)                    chunk upload      + verify

Chunks are resumable: completed chunks count as done on restart.

Usage:
  python3 progress.py          # live refresh (2 s) in an interactive terminal
  python3 progress.py --once   # one snapshot (also automatic when piped)
"""
import datetime
import glob
import os
import pwd
import re
import shutil
import subprocess
import sys
import time

PROJECT_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LOG_NAMES = ("copy.log", "upload.log", "verify-passport.log", "verify-gdrive.log")


def _text(path):
    try:
        with open(path, "r", errors="replace") as f:
            return f.read()
    except OSError:
        return ""


def _discover_work():
    default = os.path.join(PROJECT_ROOT, "tmp", "backup-work")
    if os.path.isdir(default) and any(os.path.exists(os.path.join(default, n)) for n in LOG_NAMES):
        return default
    cands = [d for d in glob.glob(os.path.join(PROJECT_ROOT, "tmp", "*work*"))
             if os.path.isdir(d) and any(os.path.exists(os.path.join(d, n)) for n in LOG_NAMES)]
    return max(cands, key=os.path.getmtime) if cands else default


def _discover_dest():
    if os.environ.get("AI_PENDRIVE_BACKUP_DEST"):
        return os.environ["AI_PENDRIVE_BACKUP_DEST"]
    if os.environ.get("AI_PENDRIVE_EXTERNAL_MOUNT"):
        return os.path.join(os.environ["AI_PENDRIVE_EXTERNAL_MOUNT"], "backups", "ai-pendrive-usb")
    try:
        user = pwd.getpwuid(os.getuid()).pw_name
    except KeyError:
        user = ""
    found = []
    for base in ([f"/run/media/{user}", f"/media/{user}"] if user else []) + ["/mnt"]:
        for d in glob.glob(base + "/*/backups/*") + glob.glob(base + "/backups/*"):
            if os.path.isdir(os.path.join(d, "chunks")) and os.path.isfile(os.path.join(d, "raw-image.size")):
                found.append(d)
    if found:
        return max(found, key=os.path.getmtime)
    return os.path.join(PROJECT_ROOT, "out", "usb-backup")


W = os.environ.get("AI_PENDRIVE_WORKDIR") or _discover_work()
DEST = _discover_dest()
EXTERNAL_MOUNT = os.environ.get("AI_PENDRIVE_EXTERNAL_MOUNT") or (
    DEST.rsplit("/backups/", 1)[0] if "/backups/" in DEST else "")
CH = os.path.join(DEST, "chunks")


def _discover_remote():
    if os.environ.get("AI_PENDRIVE_BACKUP_REMOTE"):
        return os.environ["AI_PENDRIVE_BACKUP_REMOTE"]
    m = re.search(r"^remote=(.+?)/chunks$", _text(os.path.join(W, "upload.log")), re.M)
    return m.group(1) if m else "gdrive-crypt:ai-pendrive/backups/ai-pendrive-usb"


def _discover_raw_total():
    if os.environ.get("AI_PENDRIVE_RAW_BYTES", "").isdigit():
        return int(os.environ["AI_PENDRIVE_RAW_BYTES"])
    for path in (os.path.join(DEST, "raw-image.size"), os.path.join(W, ".fullraw.size")):
        txt = _text(path).strip()
        if txt.isdigit():
            return int(txt)
    return 0


REMOTE = _discover_remote()
UPOK = os.path.join(W, "upload-state")
RAW_TOTAL = _discover_raw_total()
TOTAL_BLOCKS = (RAW_TOTAL + 2 * 1024 * 1024 - 1) // (2 * 1024 * 1024)
CHUNK_BLOCKS = 256
NCHUNKS = (TOTAL_BLOCKS + CHUNK_BLOCKS - 1) // CHUNK_BLOCKS
CHUNK_RAW = CHUNK_BLOCKS * 2 * 1024 * 1024
LAST_RAW = (TOTAL_BLOCKS - (NCHUNKS - 1) * CHUNK_BLOCKS) * 2 * 1024 * 1024
SOURCE_LABEL = "source block device -> external volume + gdrive-crypt (chunked)"

R = "\033[0m"; B = "\033[1m"; D = "\033[2m"
G = "\033[92m"; CY = "\033[96m"; Y = "\033[93m"; RD = "\033[91m"
M = "\033[95m"; BL = "\033[94m"; GR = "\033[90m"; WHT = "\033[97m"
UNITS = {"B": 1, "KiB": 1024, "MiB": 1024**2, "GiB": 1024**3, "TiB": 1024**4,
         "kB": 1000, "MB": 1000**2, "GB": 1000**3, "TB": 1000**4}


def hb(n, prec=2):
    if n is None:
        return "?"
    n = float(n)
    for u in ("B", "KiB", "MiB", "GiB", "TiB"):
        if abs(n) < 1024 or u == "TiB":
            return ("%.0f B" % n) if u == "B" else ("%.*f %s" % (prec, n, u))
        n /= 1024.0
    return "%.1f TiB" % n


def hms(s):
    if s is None or s != s or s < 0 or s == float("inf"):
        return "--:--:--"
    s = int(s)
    h, m, x = s // 3600, (s % 3600) // 60, s % 60
    return "%d:%02d:%02d" % (h, m, x) if h else "%02d:%02d" % (m, x)


def eta_text(s):
    if s is None:
        return "--:--:--"
    return "done" if s <= 0 else hms(s)


def bar(frac, width=28, color=G):
    frac = max(0.0, min(1.0, frac if frac == frac else 0.0))
    f = int(round(frac * width))
    return color + "█" * f + R + GR + "░" * (width - f) + R


def read(path, maxbytes=None):
    try:
        if maxbytes:
            with open(path, "rb") as f:
                f.seek(0, os.SEEK_END)
                sz = f.tell()
                f.seek(max(0, sz - maxbytes))
                return f.read().decode("utf-8", "replace")
        with open(path, "r", errors="replace") as f:
            return f.read()
    except OSError:
        return ""


def pids_matching(needles):
    out = []
    me = os.getpid()
    for name in os.listdir("/proc"):
        if not name.isdigit():
            continue
        pid = int(name)
        if pid == me:
            continue
        try:
            raw = open("/proc/%d/cmdline" % pid, "rb").read()
        except OSError:
            continue
        args = [a.decode("utf-8", "replace") for a in raw.split(b"\x00") if a]
        if not args:
            continue
        head = [os.path.basename(a) for a in args[:2]]
        if all(n in head for n in needles):
            out.append(pid)
    return out


def descendants(root_pids):
    children = {}
    for name in os.listdir("/proc"):
        if not name.isdigit():
            continue
        pid = int(name)
        try:
            stat = open("/proc/%d/stat" % pid).read()
            ppid = int(stat.rsplit(")", 1)[1].split()[1])
            children.setdefault(ppid, []).append(pid)
        except (OSError, ValueError, IndexError):
            continue
    out, stack = set(root_pids), list(root_pids)
    while stack:
        p = stack.pop()
        for c in children.get(p, []):
            if c not in out:
                out.add(c)
                stack.append(c)
    return out


def cmdline(pid):
    try:
        return open("/proc/%d/cmdline" % pid, "rb").read().replace(b"\x00", b" ").decode("utf-8", "replace")
    except OSError:
        return ""


def proc_io(pid):
    try:
        txt = open("/proc/%d/io" % pid).read()
        r = re.search(r"rchar:\s*(\d+)", txt)
        w = re.search(r"wchar:\s*(\d+)", txt)
        return (int(r.group(1)) if r else 0, int(w.group(1)) if w else 0)
    except OSError:
        return 0, 0


def child_bytes(root_pids, needle, field="r"):
    """Max rchar/wchar among descendant processes whose cmdline has needle."""
    best = 0
    for pid in descendants(root_pids):
        cmd = cmdline(pid)
        if needle not in cmd:
            continue
        r, w = proc_io(pid)
        best = max(best, r if field == "r" else w)
    return best


def parse_iso(text):
    m = re.search(r"(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}[+-]\d{2}:\d{2})", text)
    if not m:
        return None
    try:
        return datetime.datetime.fromisoformat(m.group(1)).timestamp()
    except ValueError:
        return None


def chunk_raw_size(n):
    return LAST_RAW if int(n) == NCHUNKS - 1 else CHUNK_RAW


def chunks_state():
    """Completed chunks on external volume (data + all 4 sidecars, sizes consistent)."""
    done = {}
    inprog = []
    if os.path.isdir(CH):
        for fn in os.listdir(CH):
            m = re.match(r"chunk-(\d+)\.raw\.zst(\.tmp)?$", fn)
            if not m:
                continue
            n = m.group(1)
            if m.group(2):
                inprog.append(n)
                continue
            pre = os.path.join(CH, f"chunk-{n}")
            try:
                rs = int(read(pre + ".raw.size").strip())
                zs = int(read(pre + ".raw.zst.size").strip())
            except ValueError:
                continue
            if (os.path.isfile(pre + ".raw.zst") and os.path.isfile(pre + ".raw.zst.sha256")
                    and os.path.isfile(pre + ".raw.sha256") and rs == chunk_raw_size(n)):
                done[n] = (rs, zs)
    raw_done = sum(v[0] for v in done.values())
    zst_done = sum(v[1] for v in done.values())
    return {"done": done, "n": len(done), "raw": raw_done, "zst": zst_done,
            "inprog": sorted(inprog)}


def table_zst_total():
    t = read(os.path.join(DEST, "chunks.sha256"))
    tot = 0
    for line in t.splitlines():
        p = line.split()
        if len(p) == 5 and p[4].isdigit():
            tot += int(p[4])
    return tot if tot > 0 else None


def parse_dd_chunk():
    """Latest dd status line + chunk id from dd-chunk.stderr tail."""
    text = read(os.path.join(W, "dd-chunk.stderr"), maxbytes=65536).replace("\r", "\n")
    cur = None
    best = None
    for line in text.splitlines():
        m = re.search(r"=== chunk (\d+) attempt", line)
        if m:
            cur = m.group(1)
            best = None
        m = re.search(r"(\d+)\s+bytes\s+\([^)]*\)\s+copied,\s+([\d.]+)\s*s,\s+([\d.]+)\s*(kB|MB|GB)/s", line)
        if m:
            b, sec, sp, unit = int(m.group(1)), float(m.group(2)), float(m.group(3)), m.group(4)
            best = (b, sec, b / sec if sec > 0 else 0.0, cur)
    return best


def parse_copy_log():
    text = read(os.path.join(W, "copy.log"))
    done = "=== copy_compress done" in text
    failed = "=== copy_compress aborted" in text
    oks = len(re.findall(r"^chunk=\d+ state=ok ", text, re.M))
    return {"start": parse_iso(text), "done": done, "failed": failed, "ok_lines": oks,
            "raw_sha": None}


def parse_upload_log():
    text = read(os.path.join(W, "upload.log"))
    start = last_ok = None
    ok_bytes = 0
    for line in text.splitlines():
        if line.startswith("=== upload_chunks start "):
            ts = parse_iso(line)
            if ts is not None:
                start = ts
        if re.match(r"^chunk=\d+ state=ok ", line):
            m = re.search(r"\bsize=(\d+)\b", line)
            if m:
                ok_bytes += int(m.group(1))
            ts = parse_iso(line)
            if ts is not None:
                last_ok = ts
    return {"text": text, "ok": "=== upload_chunks done" in text,
            "failed": "=== upload_chunks aborted" in text,
            "started": bool(text.strip()), "start": start,
            "ok_bytes": ok_bytes, "last_ok": last_ok}


def parse_rclone_stats():
    text = read(os.path.join(W, "upload-rclone.log"), maxbytes=32768)
    best = None
    for line in text.splitlines():
        m = re.search(r"Transferred:\s*([\d.]+)\s*([A-Za-z]+)\s*/\s*([\d.]+)\s*([A-Za-z]+),\s*(\d+)%,\s*([\d.]+)\s*([A-Za-z]+)/s,\s*ETA\s+(\S+)", line)
        if m and m.group(2) in UNITS and m.group(4) in UNITS and m.group(7) in UNITS:
            best = {"bytes": float(m.group(1)) * UNITS[m.group(2)],
                    "total": float(m.group(3)) * UNITS[m.group(4)],
                    "pct": int(m.group(5)),
                    "speed": float(m.group(6)) * UNITS[m.group(7)],
                    "eta": m.group(8)}
    return best


def uploaded_state(cs, zst_total):
    """(uploaded_bytes, n_ok, current_chunk_index) from local .ok markers."""
    ok = set()
    if os.path.isdir(UPOK):
        for fn in os.listdir(UPOK):
            if fn.endswith(".ok"):
                ok.add(fn[:-3])
    up_bytes = 0
    for n in ok:
        try:
            up_bytes += int(read(os.path.join(CH, f"chunk-{n}.raw.zst.size")).strip())
        except ValueError:
            pass
    return up_bytes, len(ok), max(0, len(ok))


def verify_info(path, kind):
    text = read(path)
    if not text:
        return {"exists": os.path.exists(path), "ok": False, "failed": False,
                "nok": 0, "raw": 0, "zst": 0, "global": False,
                "start": None, "first_ok": None, "last_ok": None,
                "pass_start": None, "mtime": None}
    ok = "VERIFY OK" in text
    failed = "VERIFY FAILED" in text or ("state=FAIL" in text and not ok)
    nok = raw = zst = 0
    start = first_ok = last_ok = pass_start = None
    starts = re.findall(r"^=== verify_%s start (\S+)" % kind, text, re.M)
    if starts:
        start = parse_iso(starts[-1])
    m = re.search(r"^=== verify_%s hash_pass start (\S+)" % kind, text, re.M)
    if m:
        pass_start = parse_iso(m.group(1))
    seen = set()
    for line in text.splitlines():
        m = re.match(r"verify %s chunk=(\d+) state=ok raw=(\d+) zst=(\d+)" % kind, line)
        if m and m.group(1) not in seen:
            seen.add(m.group(1))
            nok += 1
            raw += int(m.group(2))
            zst += int(m.group(3))
            ts = parse_iso(line)
            if ts is not None:
                if first_ok is None or ts < first_ok:
                    first_ok = ts
                if last_ok is None or ts > last_ok:
                    last_ok = ts
    try:
        mtime = os.path.getmtime(path)
    except OSError:
        mtime = None
    return {"exists": True, "ok": ok, "failed": failed, "nok": nok,
            "raw": raw, "zst": zst, "global": "nchunks_ok=" in text,
            "start": start, "first_ok": first_ok, "last_ok": last_ok,
            "pass_start": pass_start, "mtime": mtime}


def verify_speed(info, verified_bytes, now):
    speed = 0.0
    first = info.get("first_ok") or info.get("start")
    if first and info.get("last_ok") and info.get("nok", 0) > 0:
        dt = info["last_ok"] - first
        if dt > 0:
            speed = info["raw"] / dt
    if speed <= 0 and info.get("start") and verified_bytes > 0:
        dt = now - info["start"]
        if dt > 2:
            speed = verified_bytes / dt
    return speed


def global_hash_progress(pids):
    """Raw bytes hashed so far in the sequential global pass."""
    cur = None
    for pid in descendants(pids):
        m = re.search(r"chunk-(\d+)\.raw\.zst", cmdline(pid))
        if m:
            cur = int(m.group(1))
            break
    if cur is None:
        return 0
    base = sum(chunk_raw_size(i) for i in range(cur))
    raw_cur = chunk_raw_size(cur)
    zst_cur = int(read(os.path.join(CH, "chunk-%03d.raw.zst.size" % cur)).strip() or 0)
    got = child_bytes(pids, "zstd", "r")
    if zst_cur > 0 and raw_cur > 0:
        base += min(raw_cur, int(got * raw_cur / zst_cur))
    return min(RAW_TOTAL, base)


def verify_metrics(info, verified_bytes, chunk_frac, pids, now):
    """Separate chunk, global-hash and combined progress/ETA values."""
    if info.get("ok"):
        return {"chunk_frac": 1.0, "chunk_eta": 0.0, "global_frac": 1.0,
                "global_raw": RAW_TOTAL, "global_elapsed": 0.0,
                "overall_frac": 1.0, "overall_eta": 0.0}
    chunk_speed = verify_speed(info, verified_bytes, now)
    in_global = bool(info.get("global"))
    pass_start = info.get("pass_start") or info.get("mtime")
    chunk_bytes = RAW_TOTAL if in_global else min(RAW_TOTAL, verified_bytes)
    chunk_frac_out = 1.0 if in_global else chunk_frac
    chunk_eta = 0.0 if in_global else (
        max(0.0, RAW_TOTAL - chunk_bytes) / chunk_speed if chunk_speed > 0 else None)
    global_raw = 0
    global_elapsed = 0.0
    global_eta = None
    if in_global:
        if pass_start:
            global_elapsed = max(0.0, now - pass_start)
        if pids:
            global_raw = global_hash_progress(pids)
        if global_raw > 2 * 1024 * 1024 and global_elapsed > 2:
            global_speed = global_raw / global_elapsed
        else:
            global_speed = chunk_speed
        global_eta = max(0.0, RAW_TOTAL - global_raw) / global_speed if global_speed > 0 else None
        overall_frac = (RAW_TOTAL + global_raw) / (2.0 * RAW_TOTAL) if RAW_TOTAL else 0.0
        overall_eta = global_eta
    else:
        global_eta = RAW_TOTAL / chunk_speed if chunk_speed > 0 else None
        overall_frac = chunk_bytes / (2.0 * RAW_TOTAL) if RAW_TOTAL else 0.0
        overall_eta = (chunk_eta + global_eta) if (chunk_eta is not None and global_eta is not None) else None
    return {"chunk_frac": chunk_frac_out, "chunk_eta": chunk_eta,
            "global_frac": global_raw / RAW_TOTAL if RAW_TOTAL else 0.0,
            "global_raw": global_raw, "global_elapsed": global_elapsed,
            "global_eta": global_eta, "overall_frac": overall_frac,
            "overall_eta": overall_eta}


def safe_size(path):
    try:
        return os.path.getsize(path)
    except OSError:
        return None


def verify_rows(prefix_col, info, m, chunk_bytes, bcol, pending_detail, done_detail):
    """Render separate chunk and overall verification rows."""
    tail = R
    done = bool(info.get("ok"))
    chunk_eta = "done" if (done or info.get("global")) else eta_text(m["chunk_eta"])
    rows = ["  %s│%s verify chunks  %s %s%5.1f%%%s  %d/%d chunks  %s / %s   chunk phase ETA %s" % (
        prefix_col, tail, bar(m["chunk_frac"], 16, bcol), B + WHT,
        m["chunk_frac"] * 100, tail, NCHUNKS if done or info.get("global") else info.get("nok", 0),
        NCHUNKS, hb(RAW_TOTAL if done or info.get("global") else chunk_bytes),
        hb(RAW_TOTAL), chunk_eta)]
    if done:
        detail = done_detail
    elif info.get("global"):
        detail = "global hash %4.1f%% · %s/%s · %s" % (
            m["global_frac"] * 100, hb(m["global_raw"]), hb(RAW_TOTAL),
            hms(m["global_elapsed"]))
    else:
        detail = pending_detail
    rows.append("  %s│%s verify overall %s %s%5.1f%%%s  %s   overall ETA %s" % (
        prefix_col, tail, bar(m["overall_frac"], 16, bcol), B + WHT,
        m["overall_frac"] * 100, tail, detail,
        "done" if done else eta_text(m["overall_eta"])))
    return rows


def render():
    now = time.time()
    cs = chunks_state()
    copy = parse_copy_log()
    dd = parse_dd_chunk()
    up = parse_upload_log()
    st = parse_rclone_stats()
    vp = verify_info(os.path.join(W, "verify-passport.log"), "passport")
    vg = verify_info(os.path.join(W, "verify-gdrive.log"), "gdrive")
    manifest_exists = os.path.exists(os.path.join(DEST, "manifest.json"))
    prev_ok = os.path.exists(os.path.join(DEST, "MANIFEST.sha256"))
    zst_total_tbl = table_zst_total()
    comp_total = zst_total_tbl or cs["zst"] or None

    copy_pids = pids_matching(["chunked-copy.sh"])
    upload_pids = pids_matching(["chunked-upload.sh"])
    ver_pass_pids = pids_matching(["verify-passport.sh"])
    ver_gd_pids = pids_matching(["verify-gdrive.sh"])

    raw_done = bool(copy["done"] and os.path.exists(os.path.join(W, "raw-image.sha256")))
    copy_running = bool(copy_pids) and not copy["done"]
    copy_dead = bool(copy["start"] and not copy["done"] and not copy_running and not copy["failed"])

    # ---- PASSPORT ---------------------------------------------------------
    if raw_done:
        p_raw, p_speed, p_eta = RAW_TOTAL, 0.0, None
    elif copy_running:
        cur_raw = dd[0] if dd and dd[3] is not None and dd[3] not in cs["done"] else 0
        # if dd reported for a chunk already complete, ignore the stale line
        p_raw = min(RAW_TOTAL, cs["raw"] + min(cur_raw, CHUNK_RAW))
        p_speed = dd[2] if dd else 0.0
        p_eta = (RAW_TOTAL - p_raw) / p_speed if p_speed > 0 else None
    else:
        p_raw, p_speed, p_eta = cs["raw"], 0.0, None
    p_copy_frac = p_raw / RAW_TOTAL if RAW_TOTAL else 0.0

    if vp["ok"]:
        p_stage, p_col = "VERIFIED", G
    elif vp["failed"]:
        p_stage, p_col = "VERIFY FAILED", RD
    elif ver_pass_pids:
        p_stage, p_col = "VERIFYING", CY
    elif raw_done:
        p_stage, p_col = "COPY DONE - VERIFY PENDING", CY
    elif copy_running:
        p_stage, p_col = "COPY/COMPRESSING", Y
    elif copy["failed"]:
        p_stage, p_col = "COPY FAILED", RD
    elif copy_dead:
        p_stage, p_col = "INTERRUPTED - RESUMABLE (copy)", RD
    else:
        p_stage, p_col = "PENDING", GR

    # passport verify progress (completed chunk raw bytes + in-flight chunk)
    if vp["ok"]:
        p_ver_frac, p_ver_bytes = 1.0, RAW_TOTAL
    elif ver_pass_pids:
        inflight = 0
        if not vp["global"]:
            cur = vp["nok"]
            # in-flight chunk compressed bytes read by zstd (rchar)
            if cur < NCHUNKS:
                zb = int(read(os.path.join(CH, f"chunk-{cur:03d}.raw.zst.size")).strip() or 0)
                rb = chunk_raw_size(cur)
                got = child_bytes(ver_pass_pids, "zstd", "r")
                if zb > 0:
                    inflight = min(rb, int(got * rb / zb))
        p_ver_bytes = min(RAW_TOTAL, vp["raw"] + inflight)
        p_ver_frac = p_ver_bytes / RAW_TOTAL if RAW_TOTAL else 0.0
    else:
        p_ver_frac, p_ver_bytes = 0.0, 0
    p_ver = verify_metrics(vp, p_ver_bytes, p_ver_frac, ver_pass_pids, now) \
        if (ver_pass_pids or vp["ok"]) else {
            "chunk_frac": 0.0, "chunk_eta": None, "global_frac": 0.0,
            "global_raw": 0, "global_elapsed": 0.0, "global_eta": None,
            "overall_frac": 0.0, "overall_eta": None}

    # ---- GDRIVE -----------------------------------------------------------
    up_bytes_done, up_nok, cur_up = uploaded_state(cs, comp_total)
    total = comp_total if raw_done else None
    g_up_overall_eta = None
    if up["ok"]:
        g_up_bytes = total or up_bytes_done
        g_up_frac = 1.0
        g_up_speed, g_up_eta = 0.0, "--:--:--"
    elif up["started"] and not up["failed"]:
        bytes_now = up_bytes_done
        if st and (st["total"] or 0) > 0 and (not total or bytes_now + st["bytes"] <= (total or 0) or True):
            # rclone's per-file transferred belongs to the current chunk
            bytes_now = up_bytes_done + st["bytes"]
        if total:
            bytes_now = min(bytes_now, total)
        g_up_bytes = bytes_now
        g_up_frac = (bytes_now / total) if total else 0.0
        g_up_speed = st["speed"] if st else 0.0
        g_up_eta = st["eta"] if st else "--:--:--"
        avg_speed = 0.0
        if up["ok_bytes"] > 0 and up["start"] and up["last_ok"] and up["last_ok"] > up["start"]:
            avg_speed = up["ok_bytes"] / (up["last_ok"] - up["start"])
        if avg_speed <= 0:
            avg_speed = g_up_speed
        if total and avg_speed > 0:
            g_up_overall_eta = max(0.0, total - bytes_now) / avg_speed
    else:
        g_up_bytes, g_up_frac, g_up_speed, g_up_eta = 0, 0.0, 0.0, "--:--:--"

    upload_dead = bool(up["started"] and not up["ok"] and not upload_pids and not up["failed"]
                       and copy["done"])

    if vg["ok"]:
        g_stage, g_col = "VERIFIED", G
    elif vg["failed"]:
        g_stage, g_col = "VERIFY FAILED", RD
    elif ver_gd_pids:
        g_stage, g_col = "VERIFYING", CY
    elif up["ok"]:
        g_stage, g_col = "UPLOADED - VERIFY PENDING", CY
    elif upload_pids:
        g_stage, g_col = "UPLOADING", Y
    elif up["failed"]:
        g_stage, g_col = "UPLOAD FAILED", RD
    elif upload_dead:
        g_stage, g_col = "INTERRUPTED - RESUMABLE (upload)", RD
    else:
        g_stage, g_col = "PENDING (waits for external volume verify)", GR

    if vg["ok"]:
        g_ver_frac, g_ver_bytes = 1.0, RAW_TOTAL
    elif ver_gd_pids:
        inflight = 0
        if not vg["global"]:
            cur = vg["nok"]
            if cur < NCHUNKS:
                zb = int(read(os.path.join(CH, f"chunk-{cur:03d}.raw.zst.size")).strip() or 0)
                rb = chunk_raw_size(cur)
                got = child_bytes(ver_gd_pids, "rclone", "r")
                if zb > 0:
                    inflight = min(rb, int(got * rb / zb))
        g_ver_bytes = min(RAW_TOTAL, vg["raw"] + inflight)
        g_ver_frac = g_ver_bytes / RAW_TOTAL if RAW_TOTAL else 0.0
    else:
        g_ver_frac, g_ver_bytes = 0.0, 0
    g_ver = verify_metrics(vg, g_ver_bytes, g_ver_frac, ver_gd_pids, now) \
        if (ver_gd_pids or vg["ok"]) else {
            "chunk_frac": 0.0, "chunk_eta": None, "global_frac": 0.0,
            "global_raw": 0, "global_elapsed": 0.0, "global_eta": None,
            "overall_frac": 0.0, "overall_eta": None}

    # ---- overall phase ----------------------------------------------------
    if manifest_exists and prev_ok and vg["ok"]:
        phase, pcol = "COMPLETE", G
    elif ver_gd_pids:
        phase, pcol = "VERIFYING GDRIVE", CY
    elif vg["failed"]:
        phase, pcol = "GDRIVE VERIFY FAILED", RD
    elif vg["exists"] and not vg["ok"]:
        phase, pcol = "FINALIZING", M
    elif upload_pids:
        phase, pcol = "UPLOADING TO GDRIVE", Y
    elif up["ok"] and not vg["ok"]:
        phase, pcol = "UPLOADED - AWAITING GDRIVE VERIFY", CY
    elif up["failed"]:
        phase, pcol = "UPLOAD FAILED", RD
    elif ver_pass_pids:
        phase, pcol = "VERIFYING PASSPORT", CY
    elif vp["failed"]:
        phase, pcol = "PASSPORT VERIFY FAILED", RD
    elif copy_running:
        phase, pcol = "COPY/COMPRESS", Y
    elif raw_done and not vp["ok"]:
        phase, pcol = "PASSPORT COPY DONE - VERIFY PENDING", CY
    elif copy["failed"]:
        phase, pcol = "COPY FAILED", RD
    elif copy_dead:
        phase, pcol = "COPY INTERRUPTED (resumable)", RD
    elif upload_dead:
        phase, pcol = "UPLOAD INTERRUPTED (resumable)", RD
    else:
        phase, pcol = "WAITING", GR

    W_ = min(shutil.get_terminal_size((108, 40)).columns, 112)
    o = []
    o.append(B + CY + "╔" + "═" * (W_ - 2) + "╗" + R)
    title = " " + SOURCE_LABEL + " "
    right = " [%s] " % phase
    pad = max(0, W_ - 2 - len(title) - len(right))
    o.append(B + CY + "║" + R + B + WHT + title + R + " " * pad + pcol + right + B + CY + "║" + R)
    o.append(B + CY + "╚" + "═" * (W_ - 2) + "╝" + R)
    o.append("")

    # ======================= PASSPORT (local) ==============================
    o.append("  %s╭─ PASSPORT%s  local · %s" % (B + BL, R, DEST))
    if p_stage == "COPY/COMPRESSING":
        o.append("  %s│%s copy/compress  %s %s%5.1f%%%s  %s / %s" % (
            BL, R, bar(p_copy_frac, 28, Y), B + WHT, p_copy_frac * 100, R,
            hb(p_raw), hb(RAW_TOTAL)))
        cur = dd[3] if dd else None
        extra = "chunks %d/%d done (resumable)" % (cs["n"], NCHUNKS)
        if cur is not None and cur not in cs["done"]:
            extra += "   chunk %s: %s %s" % (cur, hb(dd[0]), "%0.1f MiB/s" % (dd[2] / 1048576))
        if p_speed > 0:
            extra += "   total %s/s" % hb(p_speed)
        if p_eta:
            extra += "   ETA %s" % hms(p_eta)
        o.append("  %s│%s                 %s" % (BL, R, extra))
    else:
        note = "%d/%d chunks, zst %s" % (cs["n"], NCHUNKS, hb(cs["zst"]))
        if raw_done:
            note += ", raw sha256 %s…" % read(os.path.join(W, "raw-image.sha256")).strip()[:16]
        elif copy_dead:
            note += " — rerun chunked-copy.sh to resume at first missing chunk"
        o.append("  %s│%s copy/compress  %s %s%5.1f%%%s  %s / %s   %s" % (
            BL, R, bar(p_copy_frac, 28, G if raw_done else GR), B + WHT,
            p_copy_frac * 100, R, hb(p_raw if not raw_done else RAW_TOTAL),
            hb(RAW_TOTAL), note))
    if p_stage == "VERIFYING":
        o.extend(verify_rows(BL, vp, p_ver, p_ver_bytes, CY,
                             "global raw sha256 pending", ""))
    elif p_stage == "VERIFIED":
        sha = read(os.path.join(W, "raw-image.sha256")).strip().split()
        detail = "chunks + global hash match (%s)" % (
            (sha[0][:16] + "…") if sha else "OK")
        o.extend(verify_rows(BL, vp, p_ver, p_ver_bytes, G, "", detail))
    else:
        failed = p_stage.endswith("FAILED")
        o.extend(verify_rows(BL, vp, p_ver, p_ver_bytes, RD if failed else GR,
                             "FAILED" if failed else "pending", ""))
    o.append("  %s│%s state          %s%s%s" % (BL, R, p_col + B, p_stage, R))
    o.append("  %s╰─%s" % (BL, R))
    o.append("")

    # ======================= GDRIVE-CRYPT (remote) =========================
    o.append("  %s╭─ GDRIVE-CRYPT%s  remote · %s/chunks" % (B + M, R, REMOTE))
    up_col = G if up["ok"] else (Y if g_stage == "UPLOADING" else GR)
    up_chunks_done = NCHUNKS if up["ok"] else up_nok
    up_chunk_frac = min(1.0, up_chunks_done / NCHUNKS) if NCHUNKS else 0.0
    cur_chunk_eta = "done" if up["ok"] else (g_up_eta if g_stage == "UPLOADING" else "--:--:--")
    overall_up_eta = "done" if up["ok"] else hms(g_up_overall_eta)
    o.append("  %s│%s upload chunks  %s %s%5.1f%%%s  %d/%d chunks   current chunk ETA %s" % (
        M, R, bar(up_chunk_frac, 22, up_col), B + WHT, up_chunk_frac * 100, R,
        up_chunks_done, NCHUNKS, cur_chunk_eta))
    o.append("  %s│%s upload overall %s %s%5.1f%%%s  %s / %s   overall ETA %s" % (
        M, R, bar(g_up_frac, 22, up_col), B + WHT, g_up_frac * 100, R,
        hb(g_up_bytes), hb(total) if total else "(copy in progress)", overall_up_eta))
    if up["ok"]:
        o.append("  %s│%s                 %suploaded OK (%d/%d chunks, %s)%s" % (
            M, R, G, up_nok, NCHUNKS, hb(total) if total else "?", R))
    elif upload_dead:
        o.append("  %s│%s                 %sinterrupted — rerun chunked-upload.sh to resume (remote-size resume)%s" % (M, R, RD, R))
    elif up["failed"]:
        o.append("  %s│%s                 %supload failed - see upload.log%s" % (M, R, RD, R))
    else:
        o.append("  %s│%s                 %sstarts after all external volume chunks are uploaded; resumable per chunk%s" % (M, R, GR, R))

    if g_stage == "VERIFYING":
        o.extend(verify_rows(M, vg, g_ver, g_ver_bytes, CY,
                             "global raw sha256 pending", ""))
    elif g_stage == "VERIFIED":
        o.extend(verify_rows(M, vg, g_ver, g_ver_bytes, G, "",
                             "chunks + global hash readback match"))
    else:
        failed = g_stage.endswith("FAILED")
        o.extend(verify_rows(M, vg, g_ver, g_ver_bytes, RD if failed else GR,
                             "FAILED" if failed else "pending", ""))
    o.append("  %s│%s state          %s%s%s" % (M, R, g_col + B, g_stage, R))
    o.append("  %s╰─%s" % (M, R))
    o.append("")

    # ---- footer / details -------------------------------------------------
    o.append("  %sPipeline%s  external volume copy %s → external volume verify %s → gdrive upload %s → gdrive verify %s → manifest %s" % (
        B, R,
        "OK" if raw_done else ("RUN" if copy_running else "pending"),
        "OK" if vp["ok"] else ("RUN" if ver_pass_pids else ("FAIL" if vp["failed"] else "pending")),
        "OK" if up["ok"] else ("RUN" if upload_pids else ("FAIL" if up["failed"] else "pending")),
        "OK" if vg["ok"] else ("RUN" if ver_gd_pids else ("FAIL" if vg["failed"] else "pending")),
        "OK" if (manifest_exists and prev_ok) else "pending"))
    if copy_running and dd:
        o.append("  %sCopy detail%s  dd %s bytes in chunk %s, avg %.1f MiB/s  chunks complete %d/%d  resume-skipped %d" % (
            B, R, f"{dd[0]:,}", dd[3], dd[2] / 1048576, cs["n"], NCHUNKS,
            max(0, cs["n"] - copy["ok_lines"]) if copy["ok_lines"] else 0))
    elif copy_dead:
        o.append("  %sResume%s  %d/%d chunks already on external volume; restart chunked-copy.sh to continue from chunk %03d" % (
            B, R, cs["n"], NCHUNKS, cs["n"]))
    for label, path in (("copy", "copy.log"), ("upload", "upload.log")):
        txt = [l for l in read(os.path.join(W, path)).splitlines() if l.strip()]
        if txt:
            o.append("  %s%-7s%s %s" % (B, label, R, txt[-1][:95]))
    o.append("")
    o.append(D + "  refresh 2s · ctrl-c to quit · script: %s" % os.path.abspath(__file__) + R)
    return "\n".join(o)


def _spawn_verify(script):
    env = os.environ.copy()
    env.update({
        "AI_PENDRIVE_WORKDIR": W,
        "AI_PENDRIVE_BACKUP_DEST": DEST,
        "AI_PENDRIVE_BACKUP_REMOTE": REMOTE,
        "AI_PENDRIVE_EXTERNAL_MOUNT": EXTERNAL_MOUNT,
        "AI_PENDRIVE_RAW_BYTES": str(RAW_TOTAL),
    })
    try:
        log = open(os.path.join(W, "progress-autostart.log"), "ab")
        subprocess.Popen(["bash", os.path.join(PROJECT_ROOT, "scripts", "backup", script)],
                         env=env, stdin=subprocess.DEVNULL, stdout=log, stderr=log,
                         start_new_session=True, close_fds=True)
        log.write(("started %s at %s\n" % (script, datetime.datetime.now().isoformat())).encode())
    except OSError as exc:
        with open(os.path.join(W, "progress-autostart.log"), "ab") as f:
            f.write(("failed to start %s: %s\n" % (script, exc)).encode())


def maybe_autostart_verify():
    """Resume a pending verification stage when progress.py is launched."""
    if "--no-autostart" in sys.argv or os.geteuid() == 0 or RAW_TOTAL <= 0:
        return
    if not os.path.isdir(DEST):
        return
    copy_done = "=== copy_compress done" in read(os.path.join(W, "copy.log"))
    upload_done = "=== upload_chunks done" in read(os.path.join(W, "upload.log"))
    if copy_done and not pids_matching(["verify-passport.sh"]):
        txt = read(os.path.join(W, "verify-passport.log"))
        if "VERIFY OK" not in txt and "VERIFY FAILED" not in txt:
            _spawn_verify("verify-passport.sh")
    if upload_done and not pids_matching(["verify-gdrive.sh"]):
        txt = read(os.path.join(W, "verify-gdrive.log"))
        if "VERIFY OK" not in txt and "VERIFY FAILED" not in txt:
            _spawn_verify("verify-gdrive.sh")


def main():
    maybe_autostart_verify()
    if "--once" in sys.argv or not sys.stdout.isatty():
        print(render())
        return
    sys.stdout.write("\033[?25l")
    try:
        while True:
            sys.stdout.write("\033[H\033[J")
            print(render(), flush=True)
            time.sleep(2)
    except KeyboardInterrupt:
        pass
    finally:
        sys.stdout.write("\033[?25h")


if __name__ == "__main__":
    main()
