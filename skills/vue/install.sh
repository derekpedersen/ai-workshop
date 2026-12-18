#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/antfu/skills"
ARGS=()
skill_selected=false

if [[ $# -eq 0 ]]; then
	set -- --all
fi

while [[ $# -gt 0 ]]; do
	case "$1" in
		--all)
			ARGS+=(--skill vue --agent '*' --yes)
			skill_selected=true
			shift
			;;
		--skill)
			if [[ $# -lt 2 ]]; then
				echo "--skill requires a value" >&2
				exit 1
			fi
			if [[ "$2" == '*' ]]; then
				ARGS+=(--skill vue)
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
	ARGS+=(--skill vue)
fi

printf 'Installing Vue skills from %s\n' "$REPO_URL"
npx --yes skills add "$REPO_URL" "${ARGS[@]}"
