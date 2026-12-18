#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/docker/skills"
ARGS=()
skill_selected=false

if [[ $# -eq 0 ]]; then
  set -- --all
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    --all)
      ARGS+=(--skill docker-build-strategies --agent '*' --yes)
      skill_selected=true
      shift
      ;;
    --skill)
      if [[ $# -lt 2 ]]; then
        echo "--skill requires a value" >&2
        exit 1
      fi
      if [[ "$2" == '*' ]]; then
        ARGS+=(--skill docker-build-strategies)
      else
        ARGS+=(--skill "$2")
      fi
      skill_selected=true
      shift 2
      ;;
    *)
      ARGS+=("$1")
      shift
      ;;
  esac
done

if [[ "$skill_selected" == false ]]; then
  ARGS+=(--skill docker-build-strategies)
fi

printf 'Installing Docker build optimization skills from %s\n' "$REPO_URL"
printf '%s\n' 'Default goal: favor the smallest practical final runtime image.'
npx --yes skills add "$REPO_URL" "${ARGS[@]}"
