#!/bin/bash
# Note: This code is purely AI-generated.
# Resolve backup paths without baking in a machine-specific username or drive name.
# Explicit AI_PENDRIVE_* environment variables always win. Otherwise discover the
# active work directory, external-volume destination, and remote from local state.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

_discover_workdir() {
  local candidate
  if [ -d "$ROOT/tmp/backup-work" ] && ls "$ROOT"/tmp/backup-work/*.log >/dev/null 2>&1; then
    echo "$ROOT/tmp/backup-work"
    return
  fi
  candidate="$(find "$ROOT/tmp" -maxdepth 1 -type d -name '*work*' 2>/dev/null \
    | while IFS= read -r d; do
        if ls "$d"/*.log >/dev/null 2>&1; then
          printf '%s\t%s\n' "$(stat -c %Y "$d")" "$d"
        fi
      done | sort -nr | head -n1 | cut -f2-)"
  echo "${candidate:-$ROOT/tmp/backup-work}"
}

_discover_dest() {
  local base d newest="" newest_t=0 t
  if [ -n "${AI_PENDRIVE_BACKUP_DEST:-}" ]; then
    echo "$AI_PENDRIVE_BACKUP_DEST"
    return
  fi
  if [ -n "${AI_PENDRIVE_EXTERNAL_MOUNT:-}" ]; then
    echo "$AI_PENDRIVE_EXTERNAL_MOUNT/backups/ai-pendrive-usb"
    return
  fi
  for base in "/run/media/$(id -un)" "/media/$(id -un)" /mnt; do
    for d in "$base"/*/backups/* "$base"/backups/*; do
      [ -d "$d/chunks" ] && [ -f "$d/raw-image.size" ] || continue
      t="$(stat -c %Y "$d" 2>/dev/null || echo 0)"
      if [ "$t" -gt "$newest_t" ]; then
        newest="$d"; newest_t="$t"
      fi
    done
  done
  echo "${newest:-$ROOT/out/usb-backup}"
}

_discover_remote() {
  local line r
  if [ -n "${AI_PENDRIVE_BACKUP_REMOTE:-}" ]; then
    echo "$AI_PENDRIVE_BACKUP_REMOTE"
    return
  fi
  line="$(grep -m1 '^remote=' "$W/upload.log" 2>/dev/null || true)"
  r="${line#remote=}"
  r="${r%/chunks}"
  echo "${r:-gdrive-crypt:ai-pendrive/backups/ai-pendrive-usb}"
}

W="${AI_PENDRIVE_WORKDIR:-$(_discover_workdir)}"
DEST="$(_discover_dest)"
REMOTE="$(_discover_remote)"
if [ -z "${EXTERNAL_MOUNT:-}" ]; then
  case "$DEST" in
    */backups/*) EXTERNAL_MOUNT="${DEST%/backups/*}" ;;
    *) EXTERNAL_MOUNT="${AI_PENDRIVE_EXTERNAL_MOUNT:-}" ;;
  esac
fi

export AI_PENDRIVE_WORKDIR="$W"
export AI_PENDRIVE_BACKUP_DEST="$DEST"
export AI_PENDRIVE_BACKUP_REMOTE="$REMOTE"
export AI_PENDRIVE_EXTERNAL_MOUNT="${EXTERNAL_MOUNT:-}"
