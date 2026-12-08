#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
WORKSHOP_TARGET_DIR="${AI_WORKSHOP_TARGET_DIR:-$HOME/.ai-workshop}"
REFERENCES_DIR="$ROOT_DIR/references"
AGENTS_MANIFEST="$ROOT_DIR/agents/manifest.tsv"
REFERENCE_PACKAGES=(golang python docker vue)

target_source="all"
package=""
project_dir=""
initial_args=("$@")

show_help() {
  cat <<'EOF'
Usage:
  ./list.sh
  ./list.sh --source all
  ./list.sh --source local
  ./list.sh --source external
  ./list.sh --source external --package golang
  ./list.sh --source agents --project-dir /path/to/project

Options:
  --source <all|local|external|agents>
      Show installed local skills, external skills, workspace agents, or all skills.
  --package <name>
      Optional filter for an external reference package when listing external installs.
  --project-dir <path>
      Existing project to inspect for installed workspace agents.
  --help
      Show this help text.

Default behavior:
  If no arguments are supplied, the script prompts interactively.
  If arguments are supplied, it runs in headless mode without prompting.
EOF
}

prompt_choice() {
  local prompt="$1"
  shift
  local options=("$@")
  local choice
  local index=1

  echo "$prompt" >&2
  for option in "${options[@]}"; do
    printf '  %s) %s\n' "$index" "$option" >&2
    index=$((index + 1))
  done

  while true; do
    read -r choice
    if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= ${#options[@]} )); then
      echo "${options[$((choice - 1))]}"
      return 0
    fi
    echo "Please choose a valid option number." >&2
  done
}

list_local_skills() {
  local target_dir="$WORKSHOP_TARGET_DIR/skills"
  if [[ ! -d "$target_dir" ]]; then
    echo "No local skills installed in $target_dir"
    return 0
  fi

  if [[ -n "$(find "$target_dir" -mindepth 1 -maxdepth 1 -type d -print -quit 2>/dev/null)" ]]; then
    find "$target_dir" -mindepth 1 -maxdepth 1 -type d | sed 's|.*/||' | sort
  else
    echo "No local skills installed in $target_dir"
  fi
}

list_project_agents() {
  local agent_dir="$project_dir/.github/agents"
  local manifest_agent harness agent_file instructions_file required_skills target_file target_instructions skill
  local package_present package_complete count=0
  local agent_skills=()

  while IFS=$'\t' read -r manifest_agent harness agent_file instructions_file required_skills || [[ -n "$manifest_agent" ]]; do
    [[ -z "$manifest_agent" || "$manifest_agent" == \#* ]] && continue
    [[ "$harness" == "vscode-copilot" ]] || continue
    target_file="$agent_dir/${agent_file##*/}"
    target_instructions="$project_dir/$instructions_file"
    package_present=false
    package_complete=true

    if [[ -f "$target_file" || -f "$target_instructions" ]]; then
      package_present=true
    fi
    if [[ ! -f "$target_file" || ! -f "$target_instructions" ]]; then
      package_complete=false
    fi

    agent_skills=()
    if [[ "$required_skills" != "-" ]]; then
      IFS=',' read -r -a agent_skills <<< "$required_skills"
    fi
    for skill in "${agent_skills[@]}"; do
      if [[ -d "$project_dir/skills/$skill" ]]; then
        package_present=true
      else
        package_complete=false
      fi
    done

    if [[ "$package_present" == true ]]; then
      if [[ "$package_complete" == true ]]; then
        printf '%s\n' "$manifest_agent"
      else
        printf '%s (incomplete package)\n' "$manifest_agent"
      fi
      count=$((count + 1))
    fi
  done < "$AGENTS_MANIFEST"

  if [[ "$count" -eq 0 ]]; then
    echo "No registered workspace agents installed in $agent_dir"
  fi
}

resolve_reference_url() {
  local selected_package="$1"
  local package_dir="$REFERENCES_DIR/$selected_package"
  local install_script="$package_dir/install.sh"

  if [[ ! -f "$install_script" ]]; then
    return 1
  fi

  local repo_value
  repo_value="$(grep '^REPO_URL=' "$install_script" 2>/dev/null | head -n 1 || true)"
  if [[ -n "$repo_value" ]]; then
    repo_value="${repo_value#REPO_URL=}"
    printf '%s\n' "$repo_value"
    return 0
  fi

  case "$selected_package" in
      golang)
        printf '%s\n' "https://github.com/samber/cc-skills-golang"
        ;;
      python|docker|vue)
        return 1
        ;;
      *)
        return 1
        ;;
    esac
}

list_external_skills() {
  if ! command -v npx >/dev/null 2>&1; then
    echo "npx is not installed; external skill inventory is unavailable."
    return 0
  fi

  if [[ -n "$package" ]]; then
    if [[ " ${REFERENCE_PACKAGES[*]} " != *" $package "* ]]; then
      echo "Unsupported reference package: $package" >&2
      return 1
    fi

    local repo_url
    repo_url="$(resolve_reference_url "$package")" || {
      echo "No external skill inventory available for package: $package" >&2
      return 1
    }

    echo "External skills from $repo_url"
    npx skills list | grep -i "${package}" || npx skills list
    return 0
  fi

  echo "Installed external skill inventory"
  npx skills list
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --source)
      target_source="$2"
      shift 2
      ;;
    --package)
      package="$2"
      shift 2
      ;;
    --project-dir)
      project_dir="$2"
      shift 2
      ;;
    -h|--help)
      show_help
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      show_help >&2
      exit 1
      ;;
  esac
done

if [[ ${#initial_args[@]} -eq 0 ]]; then
  target_source="$(prompt_choice "Choose a list source" "all" "local" "external" "agents")"
  if [[ "$target_source" == "agents" ]]; then
    echo "Enter the existing project directory to inspect:"
    read -r project_dir
  fi
fi

if [[ "$target_source" == "agents" || -n "$project_dir" ]]; then
  if [[ -z "$project_dir" || ! -d "$project_dir" ]]; then
    echo "An existing --project-dir is required to list workspace agents." >&2
    exit 1
  fi
  project_dir="$(cd "$project_dir" && pwd -P)"
fi

case "$target_source" in
  all)
    echo "== Local workshop skills =="
    list_local_skills
    echo
    echo "== External skill inventory =="
    list_external_skills
    if [[ -n "$project_dir" ]]; then
      echo
      echo "== Project workspace agents =="
      list_project_agents
    fi
    ;;
  local)
    echo "== Local workshop skills =="
    list_local_skills
    if [[ -n "$project_dir" ]]; then
      echo
      echo "== Project workspace agents =="
      list_project_agents
    fi
    ;;
  external)
    echo "== External skill inventory =="
    list_external_skills
    ;;
  agents)
    echo "== Project workspace agents: $project_dir =="
    list_project_agents
    ;;
  *)
    echo "Unsupported source: $target_source" >&2
    show_help >&2
    exit 1
    ;;
 esac
