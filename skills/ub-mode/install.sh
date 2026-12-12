#!/usr/bin/env bash
set -euo pipefail

REPO_URL="${UB_MODE_REPO_URL:-https://github.com/unclebob/ub-mode}"
ARGS=("$@")

if [[ "${#ARGS[@]}" -eq 0 ]]; then
  ARGS=(--all)
fi

printf 'Installing ub-mode skill from %s\n' "$REPO_URL"

npx --yes skills add "$REPO_URL" "${ARGS[@]}"