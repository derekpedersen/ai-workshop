#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REFERENCES_DIR="$ROOT_DIR/skills"
AGENT_MANIFEST_TOOL="$ROOT_DIR/agents/manifest.py"
SKILLS_MANIFEST_TOOL="$ROOT_DIR/skills/manifest.py"
SKILLS_DIR="$ROOT_DIR/skills"
WORKSHOP_TARGET_DIR="${AI_WORKSHOP_TARGET_DIR:-$HOME/.ai-workshop}"
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
WRAPPERS=(none copilot claude codex cursor)
REFERENCE_PACKAGES=(golang python docker vue)

show_help() {
  cat <<'EOF'
Usage:
  ./uninstall.sh
  ./uninstall.sh --source external --package golang --wrapper claude --all
  ./uninstall.sh --source external --package python --wrapper copilot --skill python-project-layout
  ./uninstall.sh --source local --skill testing
  ./uninstall.sh --source local --skill project-planning --wrapper claude
  ./uninstall.sh --source local --agent code-reviewer --project-dir /path/to/project
  ./uninstall.sh --source local --agent software-developer --project-dir /path/to/project
  ./uninstall.sh --source local --all-agents --project-dir /path/to/project

Options:
  --source <external|local>
      Choose an external reference package or local workshop content to remove.
  --package <name>
      External reference package to remove: golang, python, docker, vue.
  --wrapper <name>
      Wrapper target context: none, copilot, claude, codex, cursor. Codex and Cursor
      local skills and agents use project or user locations.
  --skill <name>
      One skill to remove. Repeat to remove multiple skills.
  --agent <name>
      Remove a local Copilot workspace agent and release its dependencies.
  --all-agents
      Remove all unchanged local Copilot workspace agents installed by this workshop.
  --project-dir <path>
      Existing project containing installed agents or Codex/Cursor skills. Required
      with Copilot/Claude agents; Codex and Cursor agents default to user scope.
      Agent removal requires Python 3 to read agents/manifest.json.
  --all
      Remove all available skills for the selected source.
  --help
      Show this help text.

Interactive mode:
  If no arguments are supplied, the installer prompts for the source and local content
  type, then asks for a package, skill, agent, or project directory as needed.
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

list_reference_packages() {
  local names=()
  for package in "${REFERENCE_PACKAGES[@]}"; do
    if [[ -d "$REFERENCES_DIR/$package" ]]; then
      names+=("$package")
    fi
  done
  printf '%s\n' "${names[@]}"
}

  manifest_cli() {
    if ! command -v python3 >/dev/null 2>&1; then
      echo "Python 3 is required to read agents/manifest.json." >&2
      return 1
    fi
    python3 "$AGENT_MANIFEST_TOOL" "$@"
  }

list_local_skills() {
  local names=()
  local target_dir
  target_dir="$(local_skills_target_dir)"
  if [[ -d "$target_dir" ]]; then
    while IFS= read -r skill; do
      names+=("$skill")
    done < <(find "$target_dir" -mindepth 1 -maxdepth 1 -type d | sed 's|.*/||' | sort)
  fi
  printf '%s\n' "${names[@]}"
}

local_skills_target_dir() {
  if [[ "$wrapper" == "codex" ]]; then
    if [[ -n "$project_dir" ]]; then
      printf '%s\n' "$project_dir/.agents/skills"
    else
      printf '%s\n' "$HOME/.agents/skills"
    fi
  elif [[ "$wrapper" == "cursor" ]]; then
    if [[ -n "$project_dir" ]]; then
      printf '%s\n' "$project_dir/.cursor/skills"
    else
      printf '%s\n' "$HOME/.cursor/skills"
    fi
  else
    printf '%s\n' "$WORKSHOP_TARGET_DIR/skills"
  fi
}

skill_manifest_cli() {
  if ! command -v python3 >/dev/null 2>&1; then
    echo "Python 3 is required to remove Codex/Cursor skills safely." >&2
    return 1
  fi
  python3 "$SKILLS_MANIFEST_TOOL" "$@"
}

agent_target_dir() {
  local project_dir="$1"
  case "$wrapper" in
    cursor)
      if [[ -n "$project_dir" ]]; then
        printf '%s\n' "$project_dir/.cursor/agents"
      else
        printf '%s\n' "$HOME/.cursor/agents"
      fi
      ;;
    codex)
      if [[ -n "$project_dir" ]]; then
        printf '%s\n' "$project_dir/.codex/agents"
      else
        printf '%s\n' "$CODEX_HOME/agents"
      fi
      ;;
    claude) printf '%s\n' "$project_dir/.claude/agents" ;;
    *) printf '%s\n' "$project_dir/.github/agents" ;;
  esac
}

agent_marker_dir() {
  local project_dir="$1"
  if [[ "$wrapper" == "codex" ]]; then
    if [[ -n "$project_dir" ]]; then
      printf '%s\n' "$project_dir/.ai-workshop/installed-agents/codex"
    else
      printf '%s\n' "$CODEX_HOME/.ai-workshop/installed-agents/codex"
    fi
  elif [[ "$wrapper" == "cursor" ]]; then
    if [[ -n "$project_dir" ]]; then
      printf '%s\n' "$project_dir/.ai-workshop/installed-agents/cursor"
    else
      printf '%s\n' "$HOME/.ai-workshop/installed-agents/cursor"
    fi
  elif [[ "$wrapper" == "claude" ]]; then
    printf '%s\n' "$project_dir/.ai-workshop/installed-agents/claude"
  else
    printf '%s\n' "$project_dir/.ai-workshop/installed-agents"
  fi
}

list_managed_agents() {
  local marker_dir
  local marker_path marker_name agent_name
  local managed_agents=()
  marker_dir="$(agent_marker_dir "$project_dir")"
  if [[ -d "$marker_dir" ]]; then
    while IFS= read -r marker_path; do
      marker_name="${marker_path##*/}"
      case "$marker_name" in
        *.agent)
          agent_name="${marker_name%.agent}"
          ;;
        *.instructions)
          agent_name="${marker_name%.instructions}"
          ;;
        *.direct)
          agent_name="${marker_name%.direct}"
          ;;
        *.required-by.*)
          agent_name="${marker_name%%.required-by.*}"
          ;;
        *.skill)
          agent_name="${marker_name%.skill}"
          ;;
        *.skill-*)
          agent_name="${marker_name%%.skill-*}"
          ;;
        *)
          continue
          ;;
      esac
      if ! array_contains "$agent_name" "${managed_agents[@]}"; then
        if resolve_agent "$agent_name"; then
          agent_name="$AGENT_ID"
        fi
      fi
      if ! array_contains "$agent_name" "${managed_agents[@]}"; then
        managed_agents+=("$agent_name")
      fi
    done < <(find "$marker_dir" -mindepth 1 -maxdepth 1 -type f | sort)
    printf '%s\n' "${managed_agents[@]}" | sort
  fi
}

list_local_agents() {
  manifest_cli list
}

resolve_agent() {
  local requested_agent="$1"
  local record
  AGENT_ID=""
  AGENT_FILE=""
  AGENT_INSTRUCTIONS_FILE=""
  AGENT_SKILLS=""
  AGENT_REQUIRED_AGENTS=""
  AGENT_LEGACY_PATHS=""

  if ! record="$(manifest_cli get "$requested_agent")"; then
    return 1
  fi
  IFS=$'\t' read -r AGENT_ID _ _ AGENT_FILE AGENT_INSTRUCTIONS_FILE AGENT_SKILLS AGENT_REQUIRED_AGENTS _ AGENT_LEGACY_PATHS <<< "$record"

  [[ -n "$AGENT_ID" ]]
}

collect_agent_closure() {
  local queue=("$@")
  local processed=()
  local dependencies=()
  local agent dependency index=0
  local available_agents=()
  AGENT_CLOSURE=()

  while IFS= read -r agent_name; do
    [[ -n "$agent_name" ]] && available_agents+=("$agent_name")
  done < <(list_local_agents)

  while (( index < ${#queue[@]} )); do
    agent="${queue[$index]}"
    index=$((index + 1))
    if array_contains "$agent" "${processed[@]}"; then
      continue
    fi
    if ! array_contains "$agent" "${available_agents[@]}" || ! resolve_agent "$agent"; then
      echo "Unknown required agent: $agent" >&2
      return 1
    fi
    processed+=("$agent")
    AGENT_CLOSURE+=("$agent")
    dependencies=()
    if [[ "$AGENT_REQUIRED_AGENTS" != "-" ]]; then
      IFS=',' read -r -a dependencies <<< "$AGENT_REQUIRED_AGENTS"
    fi
    for dependency in "${dependencies[@]}"; do
      queue+=("$dependency")
    done
  done
}

agent_has_external_references() {
  local marker_dir="$1"
  local agent="$2"
  shift 2
  local selected_roots=("$@")
  local marker_path marker_name owner

  while IFS= read -r marker_path; do
    marker_name="${marker_path##*/}"
    owner="${marker_name#*.required-by.}"
    if [[ "$owner" == "$marker_name" ]]; then
      continue
    fi
    if ! array_contains "$owner" "${selected_roots[@]}"; then
      return 0
    fi
  done < <(find "$marker_dir" -mindepth 1 -maxdepth 1 -type f -name "$agent.required-by.*" 2>/dev/null)

  return 1
}

agent_has_references() {
  local marker_dir="$1"
  local agent="$2"
  [[ -f "$marker_dir/$agent.direct" ]] ||
    [[ -n "$(find "$marker_dir" -mindepth 1 -maxdepth 1 -type f -name "$agent.required-by.*" -print -quit 2>/dev/null)" ]]
}

remove_agent_components() {
  local project_dir="$1"
  local agent="$2"
  local marker_dir
  local agent_marker instructions_marker legacy_skill_marker
  local source_agent source_instructions source_skill target_agent target_instructions target_skill
  local skill
  local required_skills=()
  local legacy_marker_supported=false

  marker_dir="$(agent_marker_dir "$project_dir")"
  agent_marker="$marker_dir/$agent.agent"
  instructions_marker="$marker_dir/$agent.instructions"
  legacy_skill_marker="$marker_dir/$agent.skill"
  if [[ "$wrapper" == "codex" || "$wrapper" == "cursor" ]]; then
    if agent_has_references "$marker_dir" "$agent"; then
      printf 'Preserving required %s agent: %s\n' "$wrapper" "$agent"
      return 0
    fi
    if ! resolve_agent "$agent"; then
      return 1
    fi
    if [[ "$wrapper" == "codex" ]]; then
      source_agent="$ROOT_DIR/.codex/agents/$agent.toml"
      target_agent="$(agent_target_dir "$project_dir")/$agent.toml"
    else
      source_agent="$ROOT_DIR/.cursor/agents/$agent.md"
      target_agent="$(agent_target_dir "$project_dir")/$agent.md"
    fi
    if [[ -f "$agent_marker" ]]; then
      if [[ ! -e "$target_agent" ]]; then
        rm -f "$agent_marker"
      elif [[ -f "$source_agent" ]] && cmp -s "$source_agent" "$target_agent"; then
        rm -f "$target_agent" "$agent_marker"
        rmdir "${target_agent%/*}" 2>/dev/null || true
        printf 'Removed %s agent: %s\n' "$wrapper" "$target_agent"
      else
        echo "Preserving changed $wrapper agent file: $target_agent" >&2
      fi
    fi
    return 0
  fi

  if [[ "$wrapper" == "claude" ]]; then
    agent_marker="$marker_dir/$agent.agent"
    instructions_marker="$marker_dir/$agent.instructions"
    legacy_skill_marker="$marker_dir/$agent.skill"
  fi
  if agent_has_references "$marker_dir" "$agent"; then
    printf 'Preserving required agent package: %s\n' "$agent"
    return 0
  fi
  if ! resolve_agent "$agent"; then
    return 1
  fi

  source_agent="$ROOT_DIR/$AGENT_FILE"
  source_instructions="$ROOT_DIR/$AGENT_INSTRUCTIONS_FILE"
  target_agent="$project_dir/.github/agents/${AGENT_FILE##*/}"
  if [[ "$wrapper" == "claude" ]]; then
    source_agent="$ROOT_DIR/.claude/agents/$agent.md"
    target_agent="$project_dir/.claude/agents/$agent.md"
  fi
  target_instructions="$project_dir/$AGENT_INSTRUCTIONS_FILE"
  if [[ "$AGENT_SKILLS" != "-" ]]; then
    IFS=',' read -r -a required_skills <<< "$AGENT_SKILLS"
  fi
  if [[ ${#required_skills[@]} -eq 1 && -f "$legacy_skill_marker" ]]; then
    legacy_marker_supported=true
  fi

  if [[ -f "$agent_marker" ]]; then
    if [[ ! -e "$target_agent" ]]; then
      rm -f "$agent_marker"
    elif [[ -f "$source_agent" ]] && cmp -s "$source_agent" "$target_agent"; then
      rm -f "$target_agent" "$agent_marker"
      rmdir "${target_agent%/*}" "${target_agent%/*/*}" 2>/dev/null || true
      printf 'Removed local agent: %s\n' "$target_agent"
    else
      echo "Preserving changed agent file: $target_agent" >&2
    fi
  fi

  if [[ -f "$instructions_marker" ]]; then
    if [[ ! -e "$target_instructions" ]]; then
      rm -f "$instructions_marker"
    elif [[ -f "$source_instructions" ]] && cmp -s "$source_instructions" "$target_instructions"; then
      rm -f "$target_instructions" "$instructions_marker"
      rmdir "${target_instructions%/*}" "$project_dir/agents" 2>/dev/null || true
      printf 'Removed canonical agent instructions: %s\n' "$target_instructions"
    else
      echo "Preserving changed agent instructions: $target_instructions" >&2
    fi
  fi

  for skill in "${required_skills[@]}"; do
    local skill_marker="$marker_dir/$agent.skill-$skill"
    if [[ ! -f "$skill_marker" && "$legacy_marker_supported" != true ]]; then
      continue
    fi
    source_skill="$SKILLS_DIR/$skill"
    target_skill="$project_dir/skills/$skill"
    if [[ ! -e "$target_skill" ]]; then
      rm -f "$skill_marker"
      if [[ "$legacy_marker_supported" == true ]]; then
        rm -f "$legacy_skill_marker"
      fi
    elif [[ -d "$source_skill" ]] && diff -qr "$source_skill" "$target_skill" >/dev/null 2>&1; then
      rm -rf "$target_skill"
      rm -f "$skill_marker"
      if [[ "$legacy_marker_supported" == true ]]; then
        rm -f "$legacy_skill_marker"
      fi
      rmdir "$project_dir/skills" 2>/dev/null || true
      printf 'Removed required skill: %s\n' "$target_skill"
    else
      echo "Preserving changed skill directory: $target_skill" >&2
    fi
  done
}

remove_local_agents() {
  local project_dir="$1"
  shift
  local selected_roots=("$@")
  local marker_dir
  local root candidate marker_path
  local available_agents=()
  local normalized_roots=()
  local candidates=()
  local found_managed=false
  local has_current_markers legacy_present legacy_path
  local legacy_paths=()

  marker_dir="$(agent_marker_dir "$project_dir")"
  if [[ ${#selected_roots[@]} -eq 0 ]]; then
    echo "No local agents selected for removal." >&2
    return 1
  fi
  while IFS= read -r agent_name; do
    [[ -n "$agent_name" ]] && available_agents+=("$agent_name")
  done < <(list_local_agents)

  for root in "${selected_roots[@]}"; do
    if ! resolve_agent "$root"; then
      echo "Unsupported local agent: $root" >&2
      return 1
    fi
    root="$AGENT_ID"
    if ! array_contains "$root" "${available_agents[@]}"; then
      echo "Unsupported local agent: $root" >&2
      return 1
    fi
    normalized_roots+=("$root")
  done
  selected_roots=("${normalized_roots[@]}")

  for root in "${selected_roots[@]}"; do
    if ! resolve_agent "$root"; then
      echo "Unsupported local agent: $root" >&2
      return 1
    fi
    has_current_markers=false
    if [[ -n "$(find "$marker_dir" -mindepth 1 -maxdepth 1 -type f \( -name "$root.*" -o -name "*.$root" \) -print -quit 2>/dev/null)" ]]; then
      has_current_markers=true
      found_managed=true
    fi
    legacy_present=false
    legacy_paths=()
    if [[ "$wrapper" != "claude" && "$wrapper" != "codex" && "$wrapper" != "cursor" && "$AGENT_LEGACY_PATHS" != "-" ]]; then
      IFS=',' read -r -a legacy_paths <<< "$AGENT_LEGACY_PATHS"
    fi
    for legacy_path in "${legacy_paths[@]}"; do
      if [[ -e "$project_dir/$legacy_path" ]]; then
        legacy_present=true
        echo "Legacy agent file detected at $project_dir/$legacy_path; back it up and remove or reconcile it manually." >&2
      fi
    done
    if [[ "$legacy_present" == true && "$has_current_markers" == false ]]; then
      return 1
    fi
    rm -f "$marker_dir/$root.direct"
  done

  if [[ "$found_managed" == false ]]; then
    echo "No workshop-managed installation found for the selected agent(s) in $project_dir." >&2
    return 1
  fi

  for root in "${selected_roots[@]}"; do
    if agent_has_external_references "$marker_dir" "$root" "${selected_roots[@]}"; then
      printf 'Preserving %s because another installed agent still requires it.\n' "$root"
      continue
    fi
    if ! collect_agent_closure "$root"; then
      return 1
    fi
    for candidate in "${AGENT_CLOSURE[@]}"; do
      if ! array_contains "$candidate" "${candidates[@]}"; then
        candidates+=("$candidate")
      fi
      if [[ "$candidate" != "$root" ]]; then
        rm -f "$marker_dir/$candidate.required-by.$root"
      fi
    done
  done

  for candidate in "${candidates[@]}"; do
    remove_agent_components "$project_dir" "$candidate"
  done

  if [[ -d "$marker_dir" ]] && [[ -z "$(find "$marker_dir" -mindepth 1 -maxdepth 1 -type f -print -quit)" ]]; then
    if [[ -z "$project_dir" && "$wrapper" == "codex" ]]; then
      rmdir "$marker_dir" "$CODEX_HOME/.ai-workshop/installed-agents" "$CODEX_HOME/.ai-workshop" 2>/dev/null || true
    elif [[ -z "$project_dir" && "$wrapper" == "cursor" ]]; then
      rmdir "$marker_dir" "$HOME/.ai-workshop/installed-agents" "$HOME/.ai-workshop" 2>/dev/null || true
    else
      rmdir "$marker_dir" "$project_dir/.ai-workshop/installed-agents" "$project_dir/.ai-workshop" 2>/dev/null || true
    fi
  fi
}

array_contains() {
  local needle="$1"
  shift
  local item
  for item in "$@"; do
    if [[ "$item" == "$needle" ]]; then
      return 0
    fi
  done
  return 1
}

remove_local_skills() {
  local target_dir
  local selected=()
  target_dir="$(local_skills_target_dir)"

  if [[ "$install_all" == true ]]; then
    while IFS= read -r skill; do
      selected+=("$skill")
    done < <(list_local_skills)
  elif [[ ${#skills[@]} -gt 0 ]]; then
    selected=("${skills[@]}")
  else
    available_skills=()
    while IFS= read -r skill; do
      [[ -n "$skill" ]] && available_skills+=("$skill")
    done < <(list_local_skills)

    if [[ ${#available_skills[@]} -gt 0 ]]; then
      selected+=("$(prompt_choice "Select a local skill to remove" "${available_skills[@]}")")
    else
      echo "No local skills are installed in $target_dir" >&2
      exit 1
    fi
  fi

  if [[ ${#selected[@]} -eq 0 ]]; then
    echo "No local skills selected for removal." >&2
    exit 1
  fi

  echo "Removing local workshop skills from $target_dir"
  for skill in "${selected[@]}"; do
    local source_dir="$target_dir/$skill"
    if [[ ! -d "$source_dir" ]]; then
      echo "Local skill not found: $skill" >&2
      continue
    fi
    if [[ "$wrapper" == "codex" || "$wrapper" == "cursor" ]]; then
      skill_manifest_cli remove "$skill" "$target_dir"
    else
      rm -rf "$source_dir"
      printf 'Removed local skill: %s -> %s\n' "$skill" "$source_dir"
    fi
  done
}

resolve_reference_url() {
  local package="$1"
  local package_dir="$REFERENCES_DIR/$package"
  local install_script="$package_dir/install.sh"

  if [[ ! -f "$install_script" ]]; then
    echo "Missing install script for package: $package" >&2
    return 1
  fi

  local repo_value
  repo_value="$(grep '^REPO_URL=' "$install_script" 2>/dev/null | head -n 1 || true)"
  if [[ -n "$repo_value" ]]; then
    repo_value="${repo_value#REPO_URL=}"
    repo_value="${repo_value%%$'\r'}"
    repo_value="${repo_value%"\n"}"
    repo_value="${repo_value#\"}"
    repo_value="${repo_value%\"}"
    if [[ "$repo_value" == *':-'* && "$repo_value" == *'}' ]]; then
      repo_value="${repo_value#*:-}"
      repo_value="${repo_value%\}}"
    fi
    printf '%s\n' "$repo_value"
    return 0
  fi

  case "$package" in
    golang)
      printf '%s\n' "https://github.com/samber/cc-skills-golang"
      ;;
    python|docker)
      return 1
      ;;
    *)
      return 1
      ;;
  esac
}

remove_reference_package() {
  local package="$1"
  local wrapper="$2"
  local uninstall_args=("${@:3}")
  local repo_url

  repo_url="$(resolve_reference_url "$package")" || {
    echo "Unable to resolve a managed upstream repository for $package" >&2
    exit 1
  }

  if [[ "$wrapper" != "none" ]]; then
    printf 'Removing external reference package: %s using wrapper context: %s\n' "$package" "$wrapper"
  else
    printf 'Removing external reference package: %s\n' "$package"
  fi

  if [[ ${#uninstall_args[@]} -eq 0 ]]; then
    uninstall_args=(--all)
  fi

  if command -v npx >/dev/null 2>&1; then
    if npx skills remove "$repo_url" "${uninstall_args[@]}"; then
      return 0
    fi
    echo "The package manager does not support direct remove for this skill library. Remove it manually or re-run the package-specific install flow." >&2
    return 1
  fi

  echo "npx is not installed; cannot remove external skill package $package automatically." >&2
  return 1
}

source="external"
package=""
wrapper="none"
install_all=false
remove_all_agents=false
project_dir=""
skills=()
agents=()
initial_args=("$@")

while [[ $# -gt 0 ]]; do
  case "$1" in
    --source)
      source="$2"
      shift 2
      ;;
    --package)
      package="$2"
      shift 2
      ;;
    --wrapper)
      wrapper="$2"
      shift 2
      ;;
    --skill)
      skills+=("$2")
      shift 2
      ;;
    --agent)
      agents+=("$2")
      shift 2
      ;;
    --all-agents)
      remove_all_agents=true
      shift
      ;;
    --project-dir)
      project_dir="$2"
      shift 2
      ;;
    --all)
      install_all=true
      shift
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
  available_packages=()
  available_skills=()

  echo "AI Workshop uninstall selector"
  source="$(prompt_choice "Choose an uninstall source" "external reference package" "local workshop content")"

  if [[ "$source" == "external reference package" ]]; then
    while IFS= read -r package_name; do
      [[ -n "$package_name" ]] && available_packages+=("$package_name")
    done < <(list_reference_packages)

    if [[ ${#available_packages[@]} -eq 0 ]]; then
      echo "No reference packages are available in $REFERENCES_DIR" >&2
      exit 1
    fi

    package="$(prompt_choice "Select a reference package" "${available_packages[@]}")"
    wrapper="$(prompt_choice "Select a wrapper context" "none" "copilot" "claude" "codex" "cursor")"
    choice=""
    choice="$(prompt_choice "Uninstall scope" "all" "specific")"
    if [[ "$choice" == "all" ]]; then
      install_all=true
    else
      install_all=false
      echo "The package manager decides which specific items can be removed in this context; falling back to the package's supported remove behavior."
      install_all=true
    fi
  else
    content_type="$(prompt_choice "Choose local content to remove" "workshop skill" "workspace agent")"
    if [[ "$content_type" == "workshop skill" ]]; then
      wrapper="$(prompt_choice "Select a wrapper target context" "none" "copilot" "claude" "codex" "cursor")"
      if [[ "$wrapper" == "codex" || "$wrapper" == "cursor" ]]; then
        skill_scope="$(prompt_choice "Select $wrapper skill scope" "user" "project")"
        if [[ "$skill_scope" == "project" ]]; then
          echo "Enter the existing project directory containing the skill:"
          read -r project_dir
          if [[ ! -d "$project_dir" ]]; then
            echo "Project directory does not exist: $project_dir" >&2
            exit 1
          fi
          project_dir="$(cd "$project_dir" && pwd -P)"
        fi
      fi
      while IFS= read -r skill_name; do
        [[ -n "$skill_name" ]] && available_skills+=("$skill_name")
      done < <(list_local_skills)

      if [[ ${#available_skills[@]} -eq 0 ]]; then
        echo "No local skills are installed in $WORKSHOP_TARGET_DIR/skills" >&2
        exit 1
      fi

      skill_name="$(prompt_choice "Select a local skill to remove" "${available_skills[@]}")"
      skills=("$skill_name")
      install_all=false
    else
      wrapper="$(prompt_choice "Select an agent wrapper" "copilot" "claude" "codex" "cursor")"
      if [[ "$wrapper" == "codex" || "$wrapper" == "cursor" ]]; then
        agent_scope="$(prompt_choice "Select $wrapper agent scope" "user" "project")"
        if [[ "$agent_scope" == "project" ]]; then
          echo "Enter the existing project directory containing the agent:"
          read -r project_dir
        fi
      else
        echo "Enter the existing project directory containing the agent:"
        read -r project_dir
      fi
      if [[ -n "$project_dir" && ! -d "$project_dir" ]]; then
        echo "Project directory does not exist: $project_dir" >&2
        exit 1
      fi
      if [[ -n "$project_dir" ]]; then
        project_dir="$(cd "$project_dir" && pwd -P)"
      fi
      available_agents=()
      while IFS= read -r agent_name; do
        [[ -n "$agent_name" ]] && available_agents+=("$agent_name")
      done < <(list_managed_agents)
      if [[ ${#available_agents[@]} -eq 0 ]]; then
        echo "No workshop-managed agents are installed in $project_dir" >&2
        exit 1
      fi
      agents+=("$(prompt_choice "Select a local agent" "${available_agents[@]}")")
    fi
  fi
fi

if [[ "$source" == "external reference package" || "$source" == "external" ]]; then
  if [[ ${#agents[@]} -gt 0 || "$remove_all_agents" == true || -n "$project_dir" ]]; then
    echo "Agent options and --project-dir are only supported with --source local." >&2
    exit 1
  fi

  if [[ -z "$package" ]]; then
    echo "A reference package is required for external uninstall." >&2
    show_help >&2
    exit 1
  fi

  if ! array_contains "$package" "${REFERENCE_PACKAGES[@]}"; then
    echo "Unsupported reference package: $package" >&2
    echo "Valid packages: ${REFERENCE_PACKAGES[*]}" >&2
    exit 1
  fi

  if ! array_contains "$wrapper" "${WRAPPERS[@]}"; then
    echo "Unsupported wrapper: $wrapper" >&2
    echo "Valid wrappers: ${WRAPPERS[*]}" >&2
    exit 1
  fi

  uninstall_args=()
  if [[ "$install_all" == true ]]; then
    uninstall_args=(--all)
  elif [[ ${#skills[@]} -gt 0 ]]; then
    for skill_name in "${skills[@]}"; do
      uninstall_args+=(--skill "$skill_name")
    done
  else
    uninstall_args=(--all)
  fi

  remove_reference_package "$package" "$wrapper" "${uninstall_args[@]}"
  exit 0
fi

if [[ "$source" == "local workshop skill" || "$source" == "local workshop content" || "$source" == "local" ]]; then
  if [[ ${#agents[@]} -gt 0 && "$remove_all_agents" == true ]]; then
    echo "Use either --agent or --all-agents, not both." >&2
    exit 1
  fi

  if [[ ( ${#agents[@]} -gt 0 || "$remove_all_agents" == true ) && -z "$project_dir" && "$wrapper" != "codex" && "$wrapper" != "cursor" ]]; then
    echo "--project-dir is required when removing agents." >&2
    show_help >&2
    exit 1
  fi

  if [[ -n "$project_dir" ]]; then
    if [[ ! -d "$project_dir" ]]; then
      echo "Project directory does not exist: $project_dir" >&2
      exit 1
    fi
    project_dir="$(cd "$project_dir" && pwd -P)"
  fi

  if [[ "$install_all" == false && ${#skills[@]} -eq 0 && ${#agents[@]} -eq 0 && "$remove_all_agents" == false ]]; then
    available_skills=()
    while IFS= read -r skill_name; do
      [[ -n "$skill_name" ]] && available_skills+=("$skill_name")
    done < <(list_local_skills)

    if [[ ${#available_skills[@]} -gt 0 ]]; then
      skills=("$(prompt_choice "Choose a local skill to remove" "${available_skills[@]}")")
    else
      echo "No local skills are installed in $(local_skills_target_dir)" >&2
      exit 1
    fi
  fi

  if [[ "$install_all" == true || ${#skills[@]} -gt 0 ]]; then
    if [[ "$wrapper" == "codex" || "$wrapper" == "cursor" ]]; then
      echo "$wrapper local skill removal target: $(local_skills_target_dir)"
    elif [[ "$wrapper" == "none" ]]; then
      echo "Local skill removal target: $WORKSHOP_TARGET_DIR/skills"
    else
      echo "Local skill removal target: $WORKSHOP_TARGET_DIR/skills (wrapper hint: $wrapper)"
    fi
    remove_local_skills
  fi

  if [[ "$remove_all_agents" == true || ${#agents[@]} -gt 0 ]]; then
    if [[ "$remove_all_agents" == true ]]; then
      while IFS= read -r agent_name; do
        [[ -n "$agent_name" ]] && agents+=("$agent_name")
      done < <(list_managed_agents)
    fi
    remove_local_agents "$project_dir" "${agents[@]}"
  fi
  exit 0
fi

echo "Unsupported uninstall source: $source" >&2
show_help >&2
exit 1
