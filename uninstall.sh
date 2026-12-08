#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REFERENCES_DIR="$ROOT_DIR/references"
AGENTS_MANIFEST="$ROOT_DIR/agents/manifest.tsv"
SKILLS_DIR="$ROOT_DIR/skills"
WORKSHOP_TARGET_DIR="${AI_WORKSHOP_TARGET_DIR:-$HOME/.ai-workshop}"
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
  ./uninstall.sh --source local --agent local-code-review --project-dir /path/to/project
  ./uninstall.sh --source local --all-agents --project-dir /path/to/project

Options:
  --source <external|local>
      Choose an external reference package or local workshop content to remove.
  --package <name>
      External reference package to remove: golang, python, docker, vue.
  --wrapper <name>
      Wrapper target context: none, copilot, claude, codex, cursor.
  --skill <name>
      One skill to remove. Repeat to remove multiple skills.
  --agent <name>
      Remove a local Copilot workspace agent installed by this workshop.
  --all-agents
      Remove all unchanged local Copilot workspace agents installed by this workshop.
  --project-dir <path>
      Existing project containing the installed agents. Required with --agent.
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
    read -r choice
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

list_local_skills() {
  local names=()
  if [[ -d "$WORKSHOP_TARGET_DIR/skills" ]]; then
    while IFS= read -r skill; do
      names+=("$skill")
    done < <(find "$WORKSHOP_TARGET_DIR/skills" -mindepth 1 -maxdepth 1 -type d | sed 's|.*/||' | sort)
  fi
  printf '%s\n' "${names[@]}"
}

list_managed_agents() {
  local marker_dir="$project_dir/.ai-workshop/installed-agents"
  local marker_path marker_name agent_name
  local managed_agents=()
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
        managed_agents+=("$agent_name")
      fi
    done < <(find "$marker_dir" -mindepth 1 -maxdepth 1 -type f | sort)
    printf '%s\n' "${managed_agents[@]}" | sort
  fi
}

list_local_agents() {
  while IFS=$'\t' read -r agent _ || [[ -n "$agent" ]]; do
    [[ -z "$agent" || "$agent" == \#* ]] && continue
    printf '%s\n' "$agent"
  done < "$AGENTS_MANIFEST"
}

resolve_agent() {
  local requested_agent="$1"
  local manifest_agent
  AGENT_HARNESS=""
  AGENT_FILE=""
  AGENT_INSTRUCTIONS_FILE=""
  AGENT_SKILLS=""

  while IFS=$'\t' read -r manifest_agent AGENT_HARNESS AGENT_FILE AGENT_INSTRUCTIONS_FILE AGENT_SKILLS || [[ -n "$manifest_agent" ]]; do
    [[ -z "$manifest_agent" || "$manifest_agent" == \#* ]] && continue
    if [[ "$manifest_agent" == "$requested_agent" ]]; then
      return 0
    fi
  done < "$AGENTS_MANIFEST"

  AGENT_HARNESS=""
  AGENT_FILE=""
  AGENT_INSTRUCTIONS_FILE=""
  AGENT_SKILLS=""
  return 1
}

remove_local_agents() {
  local project_dir="$1"
  shift
  local selected=("$@")
  local available_agents=()
  local agent skill marker_dir agent_marker instructions_marker legacy_skill_marker skill_marker
  local source_agent source_instructions source_skill target_agent target_instructions target_skill
  local found_managed=false
  local required_skills=()
  local legacy_marker_supported=false

  while IFS= read -r agent_name; do
    [[ -n "$agent_name" ]] && available_agents+=("$agent_name")
  done < <(list_local_agents)

  if [[ ${#selected[@]} -eq 0 ]]; then
    echo "No local agents selected for removal." >&2
    return 1
  fi

  marker_dir="$project_dir/.ai-workshop/installed-agents"
  for agent in "${selected[@]}"; do
    if ! array_contains "$agent" "${available_agents[@]}" || ! resolve_agent "$agent"; then
      echo "Unsupported local agent: $agent" >&2
      return 1
    fi

    if [[ "$AGENT_HARNESS" != "vscode-copilot" ]]; then
      echo "Unsupported agent harness for $agent: $AGENT_HARNESS" >&2
      return 1
    fi

    agent_marker="$marker_dir/$agent.agent"
    instructions_marker="$marker_dir/$agent.instructions"
    legacy_skill_marker="$marker_dir/$agent.skill"
    source_agent="$ROOT_DIR/$AGENT_FILE"
    source_instructions="$ROOT_DIR/$AGENT_INSTRUCTIONS_FILE"
    target_agent="$project_dir/.github/agents/${AGENT_FILE##*/}"
    target_instructions="$project_dir/$AGENT_INSTRUCTIONS_FILE"
    required_skills=()
    if [[ "$AGENT_SKILLS" != "-" ]]; then
      IFS=',' read -r -a required_skills <<< "$AGENT_SKILLS"
    fi

    if [[ -f "$agent_marker" ]]; then
      found_managed=true
      if [[ ! -e "$target_agent" ]]; then
        rm -f "$agent_marker"
      elif [[ -f "$source_agent" ]] && cmp -s "$source_agent" "$target_agent"; then
        rm -f "$target_agent" "$agent_marker"
        rmdir "$project_dir/.github/agents" "$project_dir/.github" 2>/dev/null || true
        printf 'Removed local agent: %s\n' "$target_agent"
      else
        echo "Preserving changed agent file: $target_agent" >&2
      fi
    fi

    if [[ -f "$instructions_marker" ]]; then
      found_managed=true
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

    legacy_marker_supported=false
    if [[ ${#required_skills[@]} -eq 1 && -f "$legacy_skill_marker" ]]; then
      legacy_marker_supported=true
    fi

    for skill in "${required_skills[@]}"; do
      skill_marker="$marker_dir/$agent.skill-$skill"
      if [[ ! -f "$skill_marker" && "$legacy_marker_supported" != true ]]; then
        continue
      fi

      found_managed=true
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

    if [[ ! -f "$agent_marker" && ! -f "$instructions_marker" && -z "$(find "$marker_dir" -mindepth 1 -maxdepth 1 -type f -name "$agent.skill*" -print -quit 2>/dev/null)" ]]; then
      rmdir "$marker_dir" "$project_dir/.ai-workshop" 2>/dev/null || true
    fi
  done

  if [[ "$found_managed" == false ]]; then
    echo "No workshop-managed installation found for the selected agent(s) in $project_dir." >&2
    return 1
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
  local target_dir="$WORKSHOP_TARGET_DIR/skills"
  local selected=()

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
    rm -rf "$source_dir"
    printf 'Removed local skill: %s -> %s\n' "$skill" "$source_dir"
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
    repo_value="${repo_value#\${SKILLS_REPO_URL:-}}"
    repo_value="${repo_value%%$'\r'}"
    repo_value="${repo_value%"\n"}"
    repo_value="${repo_value#\"}"
    repo_value="${repo_value%\"}"
    printf '%s\n' "$repo_value"
    return 0
  fi

  case "$package" in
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
    content_type="$(prompt_choice "Choose local content to remove" "workshop skill" "Copilot agent")"
    if [[ "$content_type" == "workshop skill" ]]; then
      wrapper="$(prompt_choice "Select a wrapper target context" "none" "copilot" "claude" "codex" "cursor")"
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
      echo "Enter the existing project directory containing the agent:"
      read -r project_dir
      if [[ ! -d "$project_dir" ]]; then
        echo "Project directory does not exist: $project_dir" >&2
        exit 1
      fi
      project_dir="$(cd "$project_dir" && pwd -P)"
      available_agents=()
      while IFS= read -r agent_name; do
        [[ -n "$agent_name" ]] && available_agents+=("$agent_name")
      done < <(list_managed_agents)
      if [[ ${#available_agents[@]} -eq 0 ]]; then
        echo "No workshop-managed agents are installed in $project_dir" >&2
        exit 1
      fi
      agents+=("$(prompt_choice "Select a local Copilot agent" "${available_agents[@]}")")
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

  if [[ ( ${#agents[@]} -gt 0 || "$remove_all_agents" == true ) && -z "$project_dir" ]]; then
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
      echo "No local skills are installed in $WORKSHOP_TARGET_DIR/skills" >&2
      exit 1
    fi
  fi

  if [[ "$install_all" == true || ${#skills[@]} -gt 0 ]]; then
    if [[ "$wrapper" == "none" ]]; then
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
