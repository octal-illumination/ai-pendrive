#!/bin/bash
# Note: This code is purely AI-generated.
# Run a command inside the pinned, isolated Debian 13 build container.

set -euo pipefail
# shellcheck source=common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

[[ $# -gt 0 ]] || die "usage: run-in-build-env.sh <command> [args...]"
require_file "$ROOT/build-env/Containerfile"
require_file "$ROOT/build-env/SNAPSHOT"
require_file "$ROOT/build-env/debian.sources.in"
require_file "$ROOT/config/apt/apt.conf"

SNAPSHOT="${AI_PENDRIVE_SNAPSHOT:-$(tr -d '[:space:]' < "$ROOT/build-env/SNAPSHOT")}"
[[ "$SNAPSHOT" =~ ^[0-9]{8}T[0-9]{6}Z$ ]] \
  || die "invalid Debian snapshot timestamp: $SNAPSHOT (expected YYYYMMDDTHHMMSSZ)"

BASE_IMAGE="${AI_PENDRIVE_BASE_IMAGE:-}"
IMAGE="${AI_PENDRIVE_BUILD_IMAGE:-ai-pendrive-build-env:$SNAPSHOT}"
ENGINE="${AI_PENDRIVE_CONTAINER_ENGINE:-}"
if [[ -z "$ENGINE" ]]; then
  for candidate in docker podman; do
    if command -v "$candidate" >/dev/null 2>&1 && "$candidate" info >/dev/null 2>&1; then
      ENGINE="$candidate"
      break
    fi
  done
fi
[[ -n "$ENGINE" ]] || die "no usable container engine (docker or podman) found"

if [[ "${AI_PENDRIVE_REBUILD_ENV:-0}" == "1" ]] \
    || ! "$ENGINE" image inspect "$IMAGE" >/dev/null 2>&1; then
  log "building build environment image: $IMAGE (snapshot $SNAPSHOT)"
  build_args=(--build-arg "DEBIAN_SNAPSHOT=$SNAPSHOT")
  [[ -z "$BASE_IMAGE" ]] || build_args+=(--build-arg "BASE_IMAGE=$BASE_IMAGE")
  "$ENGINE" build -t "$IMAGE" "${build_args[@]}" \
    -f "$ROOT/build-env/Containerfile" "$ROOT"
fi

log "running isolated command with snapshot $SNAPSHOT"
"$ENGINE" run --rm --privileged \
  -e AI_PENDRIVE_BUILD_ENV=1 \
  -e AI_PENDRIVE_SNAPSHOT="$SNAPSHOT" \
  -v "$ROOT:/work" \
  -w /work \
  "$IMAGE" "$@"
