# shellcheck shell=bash
# Note: This code is purely AI-generated.
# Interactive shell integration: conditional Node heap and unlocked-vault env.
if [[ $- == *i* ]]; then
  if command -v ai-env >/dev/null 2>&1; then
    eval "$(ai-env node bash 2>/dev/null || true)"
  fi
  if command -v ai-vault >/dev/null 2>&1; then
    eval "$(ai-vault env bash 2>/dev/null || true)"
  fi
fi
