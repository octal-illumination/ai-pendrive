#!/bin/bash
# Note: This code is purely AI-generated.
# Validate kernel config options required by the AI Pendrive image.

set -euo pipefail
CONFIG_FILE="${1:?usage: check-kernel-config.sh <config-file> <manifest>}"
MANIFEST="${2:?usage: check-kernel-config.sh <config-file> <manifest>}"
[[ -r "$CONFIG_FILE" ]] || { echo "kernel config not readable: $CONFIG_FILE" >&2; exit 1; }
[[ -r "$MANIFEST" ]] || { echo "kernel manifest not readable: $MANIFEST" >&2; exit 1; }

missing=0
checked=0
while IFS= read -r req || [[ -n "$req" ]]; do
  req="${req%%#*}"
  req="${req//[[:space:]]/}"
  [[ -n "$req" ]] || continue
  if [[ "$req" == *=* ]]; then
    key="${req%%=*}"
    want="${req#*=}"
  else
    key="$req"
    want=""
  fi
  line="$(grep -E "^${key}=|^# ${key} is not set$" "$CONFIG_FILE" | head -n 1 || true)"
  if [[ -z "$line" || "$line" == "# ${key} is not set" ]]; then
    echo "KERNEL_CONFIG_MISSING: $key" >&2
    missing=1
    continue
  fi
  val="${line#*=}"
  if [[ -n "$want" && "$val" != "$want" ]]; then
    echo "KERNEL_CONFIG_WRONG: $key=$val (want $want)" >&2
    missing=1
    continue
  fi
  if [[ -z "$want" && "$val" != "y" && "$val" != "m" ]]; then
    echo "KERNEL_CONFIG_WRONG: $key=$val (want y or m)" >&2
    missing=1
    continue
  fi
  checked=$((checked + 1))
done < "$MANIFEST"

if [[ "$missing" -ne 0 ]]; then
  echo "kernel config check failed: required options missing/disabled" >&2
  exit 1
fi
echo "kernel config check passed: $checked required options enabled in $CONFIG_FILE"
