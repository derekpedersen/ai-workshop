#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
WORKSHOP_TARGET_DIR="${AI_WORKSHOP_TARGET_DIR:-$HOME/.ai-workshop}"
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
REFERENCES_DIR="$ROOT_DIR/skills"
AGENT_MANIFEST_TOOL="$ROOT_DIR/agents/manifest.py"
REFERENCE_PACKAGES=(golang python docker vue)

target_source="all"
reference_skills=()
project_dir=""
initial_args=("$@")

show_help() {
  cat <<'EOF'
Usage:
  ./list.sh
  ./list.sh --source all
  ./list.sh --source local
  ./list.sh --source external
  ./list.sh --source external --skills golang
  ./list.sh --source agents --project-dir /path/to/project
  ./list.sh --source agents --wrapper claude --project-dir /path/to/project
  ./list.sh --source agents --wrapper codex
  ./list.sh --source agents --wrapper cursor

Options:
  --source <all|local|external|agents>
      Show installed local skills, external skills, workspace agents, or all skills.
  --skills [package ...]
      Optional external reference package filter. Repeatable; omit to list all inventory.
  --project-dir <path>
      Existing project to inspect for installed skills or agents.
      Agent listing requires Python 3 to parse agents/manifest.json.
    --wrapper <copilot|claude|codex|cursor>
      Filter agent listing to one harness (default: show installed formats).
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
    if ! read -r choice; then
      echo "Input ended while waiting for a selection." >&2
      return 1
    fi
    if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= ${#options[@]} )); then
      echo "${options[$((choice - 1))]}"
      return 0
    fi
    echo "Please choose a valid option number." >&2
  done
}

list_local_skills() {
  local target_dir="$WORKSHOP_TARGET_DIR/skills"
  if [[ "$wrapper" == "codex" ]]; then
    if [[ -n "$project_dir" ]]; then
      target_dir="$project_dir/.agents/skills"
    else
      target_dir="$HOME/.agents/skills"
    fi
  elif [[ "$wrapper" == "cursor" ]]; then
    if [[ -n "$project_dir" ]]; then
      target_dir="$project_dir/.cursor/skills"
    else
      target_dir="$HOME/.cursor/skills"
    fi
  fi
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

agent_status_for_harness() {
  local agent_id="$1"
  local harness="$2"
  local agent_dir agent_suffix target_file target_instructions path_label
  local required_agents dependency legacy_path
  local present=false complete=true legacy_present=false
  local dependencies=() legacy_paths=()

  resolve_agent "$agent_id" || return 1
  agent_id="$AGENT_ID"
  required_agents="$AGENT_REQUIRED_AGENTS"

  if [[ "$harness" == "codex" ]]; then
    if [[ -n "$project_dir" ]]; then
      agent_dir="$project_dir/.codex/agents"
      path_label=".codex/agents/$agent_id.toml"
    else
      agent_dir="$CODEX_HOME/agents"
      path_label="$CODEX_HOME/agents/$agent_id.toml"
    fi
    agent_suffix=".toml"
    target_file="$agent_dir/$agent_id$agent_suffix"
    target_instructions=""
  elif [[ "$harness" == "cursor" ]]; then
    if [[ -n "$project_dir" ]]; then
      agent_dir="$project_dir/.cursor/agents"
      path_label=".cursor/agents/$agent_id.md"
    else
      agent_dir="$HOME/.cursor/agents"
      path_label="$HOME/.cursor/agents/$agent_id.md"
    fi
    agent_suffix=".md"
    target_file="$agent_dir/$agent_id$agent_suffix"
    target_instructions=""
  elif [[ "$harness" == "claude" ]]; then
    agent_dir="$project_dir/.claude/agents"
    agent_suffix=".md"
    target_file="$agent_dir/$agent_id$agent_suffix"
    target_instructions=""
    path_label=".claude/agents/$agent_id$agent_suffix"
  else
    agent_dir="$project_dir/.github/agents"
    agent_suffix=".agent.md"
    target_file="$project_dir/$AGENT_FILE"
    target_instructions="$project_dir/$AGENT_INSTRUCTIONS_FILE"
    path_label="${AGENT_FILE#./}"
  fi

  if [[ -f "$target_file" || ( -n "$target_instructions" && -f "$target_instructions" ) ]]; then
    present=true
  fi
  if [[ ! -f "$target_file" ]]; then
    complete=false
  fi

  dependencies=()
  if [[ "$required_agents" != "-" ]]; then
    IFS=',' read -r -a dependencies <<< "$required_agents"
  fi
  for dependency in "${dependencies[@]}"; do
    if [[ ! -f "$agent_dir/$dependency$agent_suffix" ]]; then
      complete=false
    fi
  done

  if [[ "$harness" == "copilot" && "$AGENT_LEGACY_PATHS" != "-" ]]; then
    IFS=',' read -r -a legacy_paths <<< "$AGENT_LEGACY_PATHS"
  fi
  if [[ "$harness" == "copilot" && -f "$target_file" ]] && grep -Fq "$AGENT_INSTRUCTIONS_FILE" "$target_file"; then
    legacy_present=true
  fi
  for legacy_path in "${legacy_paths[@]}"; do
    if [[ -e "$project_dir/$legacy_path" ]]; then
      present=true
      legacy_present=true
    fi
  done

  AGENT_LIST_PRESENT="$present"
  if [[ "$present" == false ]]; then
    AGENT_LIST_STATUS="not installed"
  elif [[ "$legacy_present" == true ]]; then
    AGENT_LIST_STATUS="legacy ($path_label)"
  elif [[ "$complete" == true ]]; then
    AGENT_LIST_STATUS="$path_label"
  else
    AGENT_LIST_STATUS="incomplete ($path_label)"
  fi
}

list_project_agents_for_wrapper() {
  local agent_dir="$project_dir/.github/agents"
  local agent_suffix=".agent.md"
  local agent_id target_file target_instructions legacy_path dependency
  local package_present package_complete legacy_present count=0
  local dependencies=() legacy_paths=()

  if [[ "$wrapper" == "cursor" ]]; then
    if [[ -n "$project_dir" ]]; then
      agent_dir="$project_dir/.cursor/agents"
    else
      agent_dir="$HOME/.cursor/agents"
    fi
    agent_suffix=".md"
  elif [[ "$wrapper" == "claude" ]]; then
    agent_dir="$project_dir/.claude/agents"
    agent_suffix=".md"
  fi
  while IFS= read -r agent_id; do
    [[ -n "$agent_id" ]] || continue
    if ! resolve_agent "$agent_id"; then
      continue
    fi
    target_file="$project_dir/$AGENT_FILE"
    target_instructions="$project_dir/$AGENT_INSTRUCTIONS_FILE"
    if [[ "$wrapper" == "cursor" || "$wrapper" == "claude" ]]; then
      target_file="$agent_dir/$agent_id.md"
      target_instructions=""
    fi
    package_present=false
    package_complete=true
    legacy_present=false

    if [[ -f "$target_file" || -f "$target_instructions" ]]; then
      package_present=true
    fi
    if [[ "$wrapper" == "copilot" && -f "$target_file" ]] && grep -Fq "$AGENT_INSTRUCTIONS_FILE" "$target_file"; then
      legacy_present=true
    fi
    if [[ ! -f "$target_file" ]]; then
      package_complete=false
    fi

    dependencies=()
    if [[ "$AGENT_REQUIRED_AGENTS" != "-" ]]; then
      IFS=',' read -r -a dependencies <<< "$AGENT_REQUIRED_AGENTS"
    fi
    for dependency in "${dependencies[@]}"; do
      if [[ ! -f "$agent_dir/$dependency$agent_suffix" ]]; then
        package_complete=false
      fi
    done

    legacy_paths=()
    if [[ "$wrapper" == "copilot" && "$AGENT_LEGACY_PATHS" != "-" ]]; then
      IFS=',' read -r -a legacy_paths <<< "$AGENT_LEGACY_PATHS"
    fi
    for legacy_path in "${legacy_paths[@]}"; do
      if [[ -e "$project_dir/$legacy_path" ]]; then
        legacy_present=true
        package_present=true
      fi
    done

    if [[ "$package_present" == true ]]; then
      if [[ "$wrapper" == "cursor" ]]; then
        if [[ "$package_complete" == true ]]; then
          printf '%s (%s)\n' "$agent_id" "$target_file"
        else
          printf '%s (incomplete package; %s)\n' "$agent_id" "$target_file"
        fi
      elif [[ "$legacy_present" == true ]]; then
        printf '%s (legacy install; migrate before reinstalling)\n' "$agent_id"
      elif [[ "$package_complete" == true ]]; then
        printf '%s\n' "$agent_id"
      else
        printf '%s (incomplete package)\n' "$agent_id"
      fi
      count=$((count + 1))
    fi
  done < <(list_local_agents)

  if [[ "$count" -eq 0 ]]; then
    echo "No registered workspace agents installed in $agent_dir"
  fi
}

list_project_codex_agents() {
  local agent_dir agent_id target_file dependency count=0
  local dependencies=()
  if [[ -n "$project_dir" ]]; then
    agent_dir="$project_dir/.codex/agents"
  else
    agent_dir="$CODEX_HOME/agents"
  fi

  while IFS= read -r agent_id; do
    [[ -n "$agent_id" ]] || continue
    resolve_agent "$agent_id" || continue
    agent_id="$AGENT_ID"
    target_file="$agent_dir/$agent_id.toml"
    [[ -f "$target_file" ]] || continue
    dependencies=()
    if [[ "$AGENT_REQUIRED_AGENTS" != "-" ]]; then
      IFS=',' read -r -a dependencies <<< "$AGENT_REQUIRED_AGENTS"
    fi
    local complete=true
    for dependency in "${dependencies[@]}"; do
      if [[ ! -f "$agent_dir/$dependency.toml" ]]; then
        complete=false
      fi
    done
    if [[ "$complete" == true ]]; then
      printf '%s (%s)\n' "$agent_id" "$target_file"
    else
      printf '%s (incomplete package; %s)\n' "$agent_id" "$target_file"
    fi
    count=$((count + 1))
  done < <(list_local_agents)

  if [[ "$count" -eq 0 ]]; then
    echo "No registered Codex agents installed in $agent_dir"
  fi
}

list_project_agents_all_harnesses() {
  local agent_id copilot_status claude_status codex_status cursor_status
  local copilot_present claude_present codex_present cursor_present count=0

  while IFS= read -r agent_id; do
    [[ -n "$agent_id" ]] || continue
    if ! resolve_agent "$agent_id"; then
      continue
    fi
    agent_id="$AGENT_ID"
    agent_status_for_harness "$agent_id" copilot || continue
    copilot_status="$AGENT_LIST_STATUS"
    copilot_present="$AGENT_LIST_PRESENT"
    agent_status_for_harness "$agent_id" claude || continue
    claude_status="$AGENT_LIST_STATUS"
    claude_present="$AGENT_LIST_PRESENT"
    agent_status_for_harness "$agent_id" codex || continue
    codex_status="$AGENT_LIST_STATUS"
    codex_present="$AGENT_LIST_PRESENT"
    agent_status_for_harness "$agent_id" cursor || continue
    cursor_status="$AGENT_LIST_STATUS"
    cursor_present="$AGENT_LIST_PRESENT"

    if [[ "$copilot_present" == true && "$claude_present" == true ]]; then
      printf '%s: Copilot (%s); Claude (%s) [DUPLICATE: mixed VS Code formats]; Codex (%s); Cursor (%s)\n' "$agent_id" "$copilot_status" "$claude_status" "$codex_status" "$cursor_status"
    elif [[ "$copilot_present" == true || "$claude_present" == true || "$codex_present" == true ]]; then
      printf '%s: Copilot (%s); Claude (%s); Codex (%s); Cursor (%s)\n' "$agent_id" "$copilot_status" "$claude_status" "$codex_status" "$cursor_status"
    elif [[ "$cursor_present" == true ]]; then
      printf '%s: Copilot (not installed); Claude (not installed); Codex (not installed); Cursor (%s)\n' "$agent_id" "$cursor_status"
    else
      continue
    fi
    count=$((count + 1))
  done < <(list_local_agents)

  if [[ "$count" -eq 0 ]]; then
    echo "No registered workspace agents installed in $project_dir"
  fi
}

list_project_agents() {
  if [[ "$wrapper_specified" == true ]]; then
    if [[ "$wrapper" == "codex" ]]; then
      list_project_codex_agents
    else
      list_project_agents_for_wrapper
    fi
  else
    list_project_agents_all_harnesses
  fi
}

manifest_cli() {
  if ! command -v python3 >/dev/null 2>&1; then
    echo "Python 3 is required to read agents/manifest.json." >&2
    return 1
  fi
  python3 "$AGENT_MANIFEST_TOOL" "$@"
}

list_local_agents() {
  manifest_cli list
}

resolve_agent() {
  local record
  if ! record="$(manifest_cli get "$1")"; then
    return 1
  fi
  IFS=$'\t' read -r AGENT_ID _ _ AGENT_FILE AGENT_INSTRUCTIONS_FILE _ AGENT_REQUIRED_AGENTS _ AGENT_LEGACY_PATHS <<< "$record"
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
    repo_value="${repo_value#\"}"
    repo_value="${repo_value%\"}"
    if [[ "$repo_value" == *':-'* && "$repo_value" == *'}' ]]; then
      repo_value="${repo_value#*:-}"
      repo_value="${repo_value%\}}"
    fi
    printf '%s\n' "$repo_value"
    return 0
  fi

  case "$selected_package" in
      golang)
        printf '%s\n' "https://github.com/samber/cc-skills-golang"
        ;;
      python)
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

  if [[ ${#reference_skills[@]} -gt 0 ]]; then
    for package_name in "${reference_skills[@]}"; do
      if [[ " ${REFERENCE_PACKAGES[*]} " != *" $package_name "* ]]; then
        echo "Unsupported reference package: $package_name" >&2
        return 1
      fi

      local repo_url
      repo_url="$(resolve_reference_url "$package_name")" || {
        echo "No external skill inventory available for package: $package_name" >&2
        return 1
      }

      echo "External skills from $repo_url"
      npx skills list | grep -i "${package_name}" || npx skills list
    done
    return 0
  fi

  echo "Installed external skill inventory"
  npx skills list
}

wrapper="copilot"
wrapper_specified=false
while [[ $# -gt 0 ]]; do
  case "$1" in
    --source)
      target_source="$2"
      shift 2
      ;;
    --skills)
      shift
      if [[ $# -eq 0 || -z "$1" || "$1" == --* ]]; then
        echo "Option --skills requires at least one package name." >&2
        exit 1
      fi
      while [[ $# -gt 0 && "$1" != --* ]]; do
        reference_skills+=("$1")
        shift
      done
      ;;
    --project-dir)
      project_dir="$2"
      shift 2
      ;;
    --wrapper)
      if [[ $# -lt 2 || -z "$2" || "$2" == --* ]]; then
        echo "Option --wrapper requires a value." >&2
        exit 1
      fi
      wrapper="$2"
      wrapper_specified=true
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

if [[ "$wrapper" != "copilot" && "$wrapper" != "claude" && "$wrapper" != "codex" && "$wrapper" != "cursor" ]]; then
  echo "Unsupported agent wrapper: $wrapper" >&2
  exit 1
fi

if [[ ${#initial_args[@]} -eq 0 ]]; then
  target_source="$(prompt_choice "Choose a list source" "all" "local" "external" "agents")"
  if [[ "$target_source" == "agents" ]]; then
    echo "Enter the existing project directory to inspect:"
    read -r project_dir
  fi
fi

if [[ "$target_source" == "agents" || -n "$project_dir" ]]; then
  if [[ -z "$project_dir" && "$wrapper" != "codex" && "$wrapper" != "cursor" ]]; then
    echo "An existing --project-dir is required to list workspace agents." >&2
    exit 1
  fi
  if [[ -n "$project_dir" ]]; then
    if [[ ! -d "$project_dir" ]]; then
      echo "An existing --project-dir is required to list workspace agents." >&2
      exit 1
    fi
    project_dir="$(cd "$project_dir" && pwd -P)"
  fi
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
