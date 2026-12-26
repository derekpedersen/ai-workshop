#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" ]]; then
  ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fi
REFERENCES_DIR="$ROOT_DIR/skills"
SKILLS_DIR="$ROOT_DIR/skills"
AGENTS_DIR="$ROOT_DIR/.github/agents"
AGENTS_MANIFEST_TOOL="$ROOT_DIR/agents/manifest.py"
SKILLS_MANIFEST_TOOL="$ROOT_DIR/skills/manifest.py"
WORKSHOP_TARGET_DIR="${AI_WORKSHOP_TARGET_DIR:-$HOME/.ai-workshop}"
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
WRAPPERS=(none copilot claude codex cursor)
REFERENCE_PACKAGES=(golang ub-mode python docker vue)

show_help() {
  cat <<'EOF'
Usage:
  ./install.sh
  ./install.sh --agent software-developer
  ./install.sh --all-agents --project-dir /path/to/project
  ./install.sh --package golang --wrapper copilot --all
  ./install.sh --package golang --wrapper copilot --skill golang-testing
  ./install.sh --wrapper copilot
  ./install.sh --agent johnny-5-alive --skills docker golang ub-mode --wrapper copilot

Options:
  --source <external|local>
    Choose an external reference package or local workshop content. Inferred
    from --package (external) or --agent, --all-agents, --skill, or --all (local).
  --package <name>
    External reference package: golang, ub-mode, vue, docker; python is a placeholder.
  --wrapper <name>
    Assistant target: none, copilot, claude, codex, cursor. With none,
    --all installs to all assistants; a specific skill uses upstream auto-detection.
      Local Codex and Cursor skills use native project or user locations.
  --skill <name>
    One skill to install. Repeat to install multiple skills.
  --skills [package ...]
    Select external packages. Omitted or empty selects all packages.
    Repeatable; combined installs require --wrapper. Placeholders report their status.
    Cannot be combined with --package, --skill, --all, or --source external.
  --agent [name]
    Select a workspace agent and its required helpers. Empty selects all.
  --agents [name ...]
    Select multiple workspace agents. Omitted or empty selects all.
  --all-agents
    Install all local workspace agents.
  --project-dir <path>
    Existing project for agents, Codex/Cursor skills, or external references (default: current directory).
    Combined Codex and Cursor installs require an explicit project directory.
  Agent management requires Python 3 for reading agents/manifest.json.
  --all
    Install all available skills for the selected source.
  --help
    Show this help text.

Interactive mode:
  If no arguments are supplied, the installer prompts for the source and local content
  type, then asks for a package, skill, or agent as needed.
  Non-Codex local workshop skills go to $AI_WORKSHOP_TARGET_DIR/skills (default: ~/.ai-workshop/skills).
  Codex local skills go to <project>/.agents/skills or ~/.agents/skills; Cursor local skills go to <project>/.cursor/skills or ~/.cursor/skills.
  In combined installs, --wrapper is required and omitted selections default to all.
EOF
}

if [[ -z "$ROOT_DIR" || ! -f "$ROOT_DIR/agents/manifest.py" || ! -f "$ROOT_DIR/agents/manifest.json" ||
      ! -f "$ROOT_DIR/skills/manifest.py" || ! -d "$ROOT_DIR/.github/agents" ]]; then
  if [[ $# -eq 1 && ( "$1" == "--help" || "$1" == "-h" ) ]]; then
    show_help
    exit 0
  fi
  if [[ "${AI_WORKSHOP_BOOTSTRAPPED:-}" == 1 ]]; then
    echo "The downloaded workshop archive is missing required files." >&2
    exit 1
  fi
  bootstrap_dir="$(mktemp -d "${TMPDIR:-/tmp}/ai-workshop.XXXXXXXX")"
  trap 'rm -rf -- "$bootstrap_dir"' EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM
  archive="$bootstrap_dir/workshop.tar.gz"
  bundle="$bootstrap_dir/workshop"
  mkdir "$bundle"
  if ! curl -fsSL https://github.com/derekpedersen/ai-workshop/archive/refs/heads/main.tar.gz -o "$archive"; then
    echo "Failed to download the AI Workshop archive." >&2
    exit 1
  fi
  if ! tar -xzf "$archive" --strip-components=1 -C "$bundle"; then
    echo "Failed to extract the AI Workshop archive." >&2
    exit 1
  fi
  if [[ ! -f "$bundle/install.sh" ]]; then
    echo "The downloaded workshop archive is missing install.sh." >&2
    exit 1
  fi
  AI_WORKSHOP_BOOTSTRAPPED=1 bash "$bundle/install.sh" "$@"
  exit $?
fi

agent_target_dir() {

  case "$wrapper" in
    claude) printf '%s\n' "$project_dir/.claude/agents" ;;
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
    *) printf '%s\n' "$project_dir/.github/agents" ;;
  esac
}

ensure_ai_workshop_gitignore() {
  local project_dir="$1"
  local git_root gitignore
  local -a gitignores=()

  [[ -n "$project_dir" ]] || return 0
  if ! git_root="$(git -C "$project_dir" rev-parse --show-toplevel 2>/dev/null)"; then
    return 0
  fi

  gitignores+=("$project_dir/.gitignore")
  if [[ "$git_root/.gitignore" != "$project_dir/.gitignore" ]]; then
    gitignores+=("$git_root/.gitignore")
  fi

  for gitignore in "${gitignores[@]}"; do
    if [[ -f "$gitignore" ]] && {
      grep -Fqx '.ai-workshop/' "$gitignore" || grep -Fqx '/.ai-workshop/' "$gitignore";
    }; then
      continue
    fi

    if [[ -f "$gitignore" ]] && [[ -s "$gitignore" ]] && [[ "$(tail -c 1 "$gitignore")" != $'\n' ]]; then
      printf '\n' >> "$gitignore"
    fi
    printf '/.ai-workshop/\n' >> "$gitignore"
  done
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
    if ! read -r choice <&"$PROMPT_INPUT_FD"; then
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

list_local_skills() {
  local names=()
  if [[ -d "$SKILLS_DIR" ]]; then
    while IFS= read -r skill; do
      if [[ ! -f "$SKILLS_DIR/$skill/install.sh" ]]; then
        names+=("$skill")
      fi
    done < <(find "$SKILLS_DIR" -mindepth 1 -maxdepth 1 -type d | sed 's|.*/||' | sort)
  fi
  printf '%s\n' "${names[@]}"
}

list_local_agents() {
  manifest_cli list
}

manifest_cli() {
  if ! command -v python3 >/dev/null 2>&1; then
    echo "Python 3 is required to read agents/manifest.json." >&2
    return 1
  fi
  python3 "$AGENTS_MANIFEST_TOOL" "$@"
}

resolve_agent() {
  local requested_agent="$1"
  local record
  AGENT_ID=""
  AGENT_HARNESS=""
  AGENT_FILE=""
  AGENT_REQUIRED_AGENTS=""
  AGENT_LEGACY_PATHS=""

  if ! record="$(manifest_cli get "$requested_agent")"; then
    return 1
  fi
  IFS=$'\t' read -r AGENT_ID _ AGENT_HARNESS AGENT_FILE _ _ AGENT_REQUIRED_AGENTS _ AGENT_LEGACY_PATHS <<< "$record"

  [[ -n "$AGENT_ID" ]]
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

install_local_skills() {
  local target_dir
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
  else
    target_dir="$WORKSHOP_TARGET_DIR/skills"
  fi
  mkdir -p "$target_dir"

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

    if [[ ${#available_skills[@]} -eq 0 ]]; then
      echo "No local skills are available in $SKILLS_DIR" >&2
      exit 1
    fi

    selected+=("$(prompt_choice "Select a local skill to install" "${available_skills[@]}")")
  fi

  if [[ ${#selected[@]} -eq 0 ]]; then
    echo "No local skills selected." >&2
    exit 1
  fi

  echo "Installing local workshop skills into $target_dir"
  if [[ "$wrapper" == "codex" || "$wrapper" == "cursor" ]]; then
    skill_manifest_cli validate >/dev/null
  fi
  for skill in "${selected[@]}"; do
    local source_dir="$SKILLS_DIR/$skill"
    if [[ ! -d "$source_dir" || -f "$source_dir/install.sh" ]]; then
      echo "Local skill not found: $skill" >&2
      exit 1
    fi
    if [[ "$wrapper" == "codex" || "$wrapper" == "cursor" ]]; then
      skill_manifest_cli render "$skill" "$target_dir"
    else
      cp -R "$source_dir" "$target_dir/"
      printf 'Installed local skill: %s -> %s/%s\n' "$skill" "$target_dir" "$skill"
    fi
  done
}

skill_manifest_cli() {
  if ! command -v python3 >/dev/null 2>&1; then
    echo "Python 3 is required to package Codex/Cursor skills." >&2
    return 1
  fi
  python3 "$SKILLS_MANIFEST_TOOL" "$@"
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
    agent="$AGENT_ID"
    if array_contains "$agent" "${processed[@]}"; then
      continue
    fi
    if [[ "$AGENT_HARNESS" != "vscode-copilot" ]]; then
      echo "Unsupported agent harness for $agent: $AGENT_HARNESS" >&2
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

preflight_local_agent() {
  local project_dir="$1"
  local agent="$2"
  local source_agent target_agent target_dir
  local legacy_path legacy_paths=()

  resolve_agent "$agent" || return 1
  target_dir="$(agent_target_dir "$project_dir")"
  source_agent="$ROOT_DIR/$AGENT_FILE"
  target_agent="$target_dir/${AGENT_FILE##*/}"
  if [[ "$wrapper" == "codex" ]]; then
    source_agent="$ROOT_DIR/.codex/agents/$agent.toml"
    target_agent="$target_dir/$agent.toml"
  elif [[ "$wrapper" == "cursor" ]]; then
    source_agent="$ROOT_DIR/.cursor/agents/$agent.md"
    target_agent="$target_dir/$agent.md"
  elif [[ "$wrapper" == "claude" ]]; then
    source_agent="$ROOT_DIR/.claude/agents/$agent.md"
    target_agent="$target_dir/$agent.md"
  elif [[ "$AGENT_LEGACY_PATHS" != "-" ]]; then
    IFS=',' read -r -a legacy_paths <<< "$AGENT_LEGACY_PATHS"
  fi
  if [[ -n "$project_dir" && "$wrapper" != "codex" && "$wrapper" != "cursor" ]]; then
    for legacy_path in "${legacy_paths[@]}"; do
      if [[ -e "$project_dir/$legacy_path" ]]; then
        echo "Legacy agent copy detected at $project_dir/$legacy_path. Back it up and remove or reconcile it before installing $agent." >&2
        return 1
      fi
    done
  fi
  if [[ ! -f "$source_agent" ]]; then
    echo "Generated agent is missing for $agent." >&2
    return 1
  fi
  if [[ -e "$target_agent" ]]; then
    if [[ ( "$wrapper" == "codex" || "$wrapper" == "cursor" ) && ! -f "$(agent_marker_dir "$project_dir")/$agent.agent" ]]; then
      echo "Agent install conflict: $target_agent exists but is not workshop-managed." >&2
      return 1
    fi
    if ! cmp -s "$source_agent" "$target_agent"; then
      echo "Agent install conflict: $target_agent already exists and differs from the workshop version." >&2
      return 1
    fi
  fi
}

install_local_agent_files() {
  local project_dir="$1"
  local agent="$2"
  local marker_dir source_agent target_agent target_dir

  resolve_agent "$agent" || return 1
  marker_dir="$(agent_marker_dir "$project_dir")"
  target_dir="$(agent_target_dir "$project_dir")"
  source_agent="$ROOT_DIR/$AGENT_FILE"
  target_agent="$target_dir/${AGENT_FILE##*/}"
  if [[ "$wrapper" == "codex" ]]; then
    source_agent="$ROOT_DIR/.codex/agents/$agent.toml"
    target_agent="$target_dir/$agent.toml"
  elif [[ "$wrapper" == "cursor" ]]; then
    source_agent="$ROOT_DIR/.cursor/agents/$agent.md"
    target_agent="$target_dir/$agent.md"
  elif [[ "$wrapper" == "claude" ]]; then
    source_agent="$ROOT_DIR/.claude/agents/$agent.md"
    target_agent="$target_dir/$agent.md"
  fi

  mkdir -p "$target_dir" "$marker_dir"
  if [[ ! -e "$target_agent" ]]; then
    cp "$source_agent" "$target_agent"
    : > "$marker_dir/$agent.agent"
    printf 'Installed local agent: %s -> %s\n' "$agent" "$target_agent"
  fi
}

preflight_agent_harness() {
  local project_dir="$1"
  local selected_harness other_harness agent other_path legacy_path
  local legacy_paths=()

  if [[ "$wrapper" == "codex" || "$wrapper" == "cursor" ]]; then
    return 0
  elif [[ "$wrapper" == "claude" ]]; then
    selected_harness="claude"
    other_harness="copilot"
  else
    selected_harness="copilot"
    other_harness="claude"
  fi

  while IFS= read -r agent; do
    [[ -n "$agent" ]] || continue
    resolve_agent "$agent" || continue
    if [[ "$other_harness" == "copilot" ]]; then
      other_path="$project_dir/$AGENT_FILE"
    else
      other_path="$project_dir/.claude/agents/$AGENT_ID.md"
    fi
    if [[ -e "$other_path" ]]; then
      echo "Agent harness conflict: $AGENT_ID already exists at $other_path." >&2
      echo "This project supports one workshop agent format at a time. Remove or migrate the existing copy before installing $selected_harness agents; no files were changed." >&2
      return 1
    fi
    if [[ "$other_harness" == "copilot" && "$AGENT_LEGACY_PATHS" != "-" ]]; then
      IFS=',' read -r -a legacy_paths <<< "$AGENT_LEGACY_PATHS"
      for legacy_path in "${legacy_paths[@]}"; do
        other_path="$project_dir/$legacy_path"
        if [[ -e "$other_path" ]]; then
          echo "Agent harness conflict: legacy $AGENT_ID agent exists at $other_path." >&2
          echo "This project supports one workshop agent format at a time. Remove or migrate the existing copy before installing $selected_harness agents; no files were changed." >&2
          return 1
        fi
      done
    fi
  done < <(list_local_agents)
}

install_local_agents() {
  local project_dir="$1"
  shift
  local roots=("$@")
  local agent root dependency
  local marker_dir
  local closure=()
  local normalized_roots=()

  marker_dir="$(agent_marker_dir "$project_dir")"
  manifest_cli validate >/dev/null || return 1

  if [[ ${#roots[@]} -eq 0 ]]; then
    echo "No local agents selected." >&2
    return 1
  fi

  if ! preflight_agent_harness "$project_dir"; then
    return 1
  fi

  ensure_ai_workshop_gitignore "$project_dir"

  for agent in "${roots[@]}"; do
    if ! resolve_agent "$agent"; then
      echo "Unsupported local agent: $agent" >&2
      return 1
    fi
    normalized_roots+=("$AGENT_ID")
  done
  roots=("${normalized_roots[@]}")

  if ! collect_agent_closure "${roots[@]}"; then
    return 1
  fi
  closure=("${AGENT_CLOSURE[@]}")

  for agent in "${closure[@]}"; do
    if ! preflight_local_agent "$project_dir" "$agent"; then
      return 1
    fi
  done

  for agent in "${closure[@]}"; do
    install_local_agent_files "$project_dir" "$agent"
  done

  mkdir -p "$marker_dir"
  for root in "${roots[@]}"; do
    : > "$marker_dir/$root.direct"
    if ! collect_agent_closure "$root"; then
      return 1
    fi
    for dependency in "${AGENT_CLOSURE[@]}"; do
      if [[ "$dependency" != "$root" ]]; then
        : > "$marker_dir/$dependency.required-by.$root"
      fi
    done
  done
}

install_reference_package() {
  local package="$1"
  local wrapper="$2"
  local install_args=("${@:3}")
  local package_dir="$REFERENCES_DIR/$package"
  local install_script="$package_dir/install.sh"

  if [[ ! -d "$package_dir" ]]; then
    echo "Reference package not found: $package" >&2
    exit 1
  fi

  if [[ ! -f "$install_script" ]]; then
    echo "Missing install script for package: $package" >&2
    exit 1
  fi

  if [[ "$wrapper" == "none" ]]; then
    printf 'Installing external reference package: %s (base install)\n' "$package"
    "$install_script" "${install_args[@]}"
    return
  fi

  printf 'Installing external reference package: %s using %s wrapper\n' "$package" "$wrapper"
  "$install_script" "${install_args[@]}"
}

source=""
package=""
wrapper="none"
wrapper_specified=false
combined_requested=false
all_reference_skills=false
install_all=false
install_all_agents=false
project_dir=""
skills=()
reference_skills=()
agents=()
initial_args=("$@")
PROMPT_INPUT_FD=0
if [[ ${#initial_args[@]} -eq 0 && ! -t 0 ]]; then
  if { exec 3</dev/tty; } 2>/dev/null; then
    PROMPT_INPUT_FD=3
  fi
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    --source|--package|--wrapper|--skill|--project-dir)
      if [[ $# -lt 2 || -z "$2" || "$2" == --* ]]; then
        echo "Option $1 requires a value." >&2
        exit 1
      fi
      ;;
  esac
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
      wrapper_specified=true
      shift 2
      ;;
    --skill)
      skills+=("$2")
      shift 2
      ;;
    --skills)
      combined_requested=true
      shift
      if [[ $# -eq 0 || -z "$1" || "$1" == --* ]]; then
        all_reference_skills=true
        if [[ $# -gt 0 && -z "$1" ]]; then shift; fi
      else
        while [[ $# -gt 0 && "$1" != --* ]]; do
          if ! array_contains "$1" "${reference_skills[@]}"; then
            reference_skills+=("$1")
          fi
          shift
        done
      fi
      ;;
    --agent)
      shift
      if [[ $# -eq 0 || -z "$1" || "$1" == --* ]]; then
        combined_requested=true
        install_all_agents=true
        if [[ $# -gt 0 && -z "$1" ]]; then shift; fi
      else
        agents+=("$1")
        shift
      fi
      ;;
    --agents)
      combined_requested=true
      shift
      if [[ $# -eq 0 || -z "$1" || "$1" == --* ]]; then
        install_all_agents=true
        if [[ $# -gt 0 && -z "$1" ]]; then shift; fi
      else
        while [[ $# -gt 0 && "$1" != --* ]]; do
          if ! array_contains "$1" "${agents[@]}"; then
            agents+=("$1")
          fi
          shift
        done
      fi
      ;;
    --all-agents)
      install_all_agents=true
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

  echo "AI Workshop install selector"
  source="$(prompt_choice "Choose an install source" "external reference package" "local workshop content")"

  if [[ "$source" == "external reference package" ]]; then
    while IFS= read -r package_name; do
      [[ -n "$package_name" ]] && available_packages+=("$package_name")
    done < <(list_reference_packages)

    if [[ ${#available_packages[@]} -eq 0 ]]; then
      echo "No reference packages are available in $REFERENCES_DIR" >&2
      exit 1
    fi

    echo "Python is a placeholder; Go, ub-mode, Vue, and Docker install upstream skills."
    package="$(prompt_choice "Select a reference package" "${available_packages[@]}")"
    wrapper="$(prompt_choice "Select a wrapper" "none" "copilot" "claude" "codex" "cursor")"
    echo "Install all skills in this package or choose specific skills?"
    choice=""
    choice="$(prompt_choice "Install scope" "all" "specific")"
    if [[ "$choice" == "all" ]]; then
      install_all=true
    else
      echo "Enter the skill name to install:"
      if ! read -r skill_name <&"$PROMPT_INPUT_FD" || [[ -z "$skill_name" ]]; then
        echo "A skill name is required." >&2
        exit 1
      fi
      skills=("$skill_name")
    fi
  else
    content_type="$(prompt_choice "Choose local content to install" "workshop skill" "workspace agent")"
    wrapper="$(prompt_choice "Select a local wrapper" "none" "copilot" "claude" "codex" "cursor")"
    wrapper_specified=true
    if [[ "$content_type" == "workshop skill" ]]; then
      while IFS= read -r skill_name; do
        [[ -n "$skill_name" ]] && available_skills+=("$skill_name")
      done < <(list_local_skills)

      if [[ ${#available_skills[@]} -eq 0 ]]; then
        echo "No local skills are available in $SKILLS_DIR" >&2
        exit 1
      fi

      skill_name="$(prompt_choice "Select a local skill" "${available_skills[@]}" "all skills")"
      if [[ "$skill_name" == "all skills" ]]; then
        install_all=true
      else
        skills=("$skill_name")
      fi
    else
      available_agents=()
      while IFS= read -r agent_name; do
        [[ -n "$agent_name" ]] && available_agents+=("$agent_name")
      done < <(list_local_agents)

      if [[ ${#available_agents[@]} -eq 0 ]]; then
        echo "No local agents are available in $AGENTS_DIR" >&2
        exit 1
      fi

      agent_choice="$(prompt_choice "Select a local agent" "${available_agents[@]}" "all agents")"
      if [[ "$agent_choice" == "all agents" ]]; then
        install_all_agents=true
      else
        agents+=("$agent_choice")
      fi
    fi
  fi
fi

if [[ -z "$source" ]]; then
  if [[ -n "$package" ]]; then
    source="external"
  else
    source="local"
  fi
fi

if ! array_contains "$wrapper" "${WRAPPERS[@]}"; then
  echo "Unsupported wrapper: $wrapper" >&2
  echo "Valid wrappers: ${WRAPPERS[*]}" >&2
  exit 1
fi

  if [[ "$wrapper_specified" == true && "$wrapper" != "codex" && "$wrapper" != "cursor" && "$source" == "local" && -z "$package" && ${#skills[@]} -eq 0 && "$install_all" == false ]]; then
  combined_requested=true
fi

if [[ "$combined_requested" == true ]]; then
  if [[ "$wrapper_specified" != true ]]; then
    echo "Combined installs require an explicit --wrapper." >&2
    exit 1
  fi
  if [[ "$source" != "local" || -n "$package" || ${#skills[@]} -gt 0 || "$install_all" == true ]]; then
    echo "--skills cannot be combined with --source external, --package, --skill, or --all." >&2
    exit 1
  fi
  if [[ ${#agents[@]} -gt 0 && "$install_all_agents" == true ]]; then
    echo "Use either --agent or --all-agents, not both." >&2
    exit 1
  fi
  if [[ "$all_reference_skills" == true && ${#reference_skills[@]} -gt 0 ]]; then
    echo "Use either an empty --skills selection or specific packages, not both." >&2
    exit 1
  fi
  if [[ ( "$wrapper" == "codex" || "$wrapper" == "cursor" ) && -z "$project_dir" ]]; then
    echo "Combined $wrapper installs require an explicit --project-dir." >&2
    exit 1
  fi
  if [[ ${#reference_skills[@]} -eq 0 ]]; then
    reference_skills=("${REFERENCE_PACKAGES[@]}")
  fi
  if [[ ${#agents[@]} -eq 0 ]]; then
    install_all_agents=true
  fi
  project_dir="${project_dir:-.}"
  if [[ ! -d "$project_dir" ]]; then
    echo "Project directory does not exist: $project_dir" >&2
    exit 1
  fi
  project_dir="$(cd "$project_dir" && pwd -P)"
  for package_name in "${reference_skills[@]}"; do
    if ! array_contains "$package_name" "${REFERENCE_PACKAGES[@]}"; then
      echo "Unsupported reference package: $package_name" >&2
      exit 1
    fi
    if [[ ! -f "$REFERENCES_DIR/$package_name/install.sh" ]]; then
      echo "Missing install script for package: $package_name" >&2
      exit 1
    fi
  done

  if [[ "$install_all_agents" == true ]]; then
    manifest_cli validate >/dev/null
    while IFS= read -r agent_name; do
      [[ -n "$agent_name" ]] && agents+=("$agent_name")
    done < <(list_local_agents)
  fi
  if [[ ${#agents[@]} -gt 0 ]]; then
    echo "Local agent installation project: $project_dir"
    install_local_agents "$project_dir" "${agents[@]}"
  fi

  cd -- "$project_dir"
  install_args=()
  if [[ "$wrapper" == "none" ]]; then
    install_args=(--all)
  else
    install_args=(--skill '*')
    case "$wrapper" in
      copilot) install_args+=(--agent github-copilot) ;;
      claude) install_args+=(--agent claude-code) ;;
      codex|cursor) install_args+=(--agent "$wrapper") ;;
    esac
    install_args+=(--yes)
  fi
  failed_packages=()
  processed_packages=()
  for package_name in "${reference_skills[@]}"; do
    if install_reference_package "$package_name" "$wrapper" "${install_args[@]}"; then
      processed_packages+=("$package_name")
    else
      echo "Failed to install reference package: $package_name" >&2
      failed_packages+=("$package_name")
    fi
  done
  [[ ${#processed_packages[@]} -eq 0 ]] || printf 'Processed reference packages: %s\n' "${processed_packages[*]}"
  if [[ ${#failed_packages[@]} -gt 0 ]]; then
    printf 'Failed reference packages: %s\n' "${failed_packages[*]}" >&2
    exit 1
  fi
  exit 0
fi

if [[ "$install_all" == true && ${#skills[@]} -gt 0 ]]; then
  echo "Use either --all or --skill, not both." >&2
  exit 1
fi

if [[ "$source" == "external reference package" || "$source" == "external" ]]; then
  if [[ ${#agents[@]} -gt 0 || "$install_all_agents" == true ]]; then
    echo "Agent options are only supported with --source local." >&2
    exit 1
  fi
  if [[ -z "$package" ]]; then
    echo "A reference package is required for external installs." >&2
    show_help >&2
    exit 1
  fi

  if ! array_contains "$package" "${REFERENCE_PACKAGES[@]}"; then
    echo "Unsupported reference package: $package" >&2
    echo "Valid packages: ${REFERENCE_PACKAGES[*]}" >&2
    exit 1
  fi

  if [[ -n "$project_dir" ]]; then
    if [[ ! -d "$project_dir" ]]; then
      echo "Project directory does not exist: $project_dir" >&2
      exit 1
    fi
    cd -- "$project_dir"
  fi

  install_args=()
  if [[ "$wrapper" == "none" && ( "$install_all" == true || ${#skills[@]} -eq 0 ) ]]; then
    install_args=(--all)
  else
    if [[ "$install_all" == true || ${#skills[@]} -eq 0 ]]; then
      install_args=(--skill '*')
    else
      for skill_name in "${skills[@]}"; do
        install_args+=(--skill "$skill_name")
      done
    fi
    case "$wrapper" in
      copilot) install_args+=(--agent github-copilot) ;;
      claude) install_args+=(--agent claude-code) ;;
      codex|cursor) install_args+=(--agent "$wrapper") ;;
    esac
    install_args+=(--yes)
  fi

  printf 'External reference project: %s\n' "$(pwd -P)"
  install_reference_package "$package" "$wrapper" "${install_args[@]}"
  exit 0
fi

if [[ "$source" == "local workshop skill" || "$source" == "local workshop content" || "$source" == "local" ]]; then
  if [[ -n "$package" ]]; then
    echo "--package is only supported with --source external." >&2
    exit 1
  fi
  if [[ ${#agents[@]} -gt 0 && "$install_all_agents" == true ]]; then
    echo "Use either --agent or --all-agents, not both." >&2
    exit 1
  fi

  if [[ ( ${#agents[@]} -gt 0 || "$install_all_agents" == true ) && -z "$project_dir" && "$wrapper" != "codex" && "$wrapper" != "cursor" ]]; then
    project_dir="."
  fi

  if [[ -n "$project_dir" ]]; then
    if [[ ! -d "$project_dir" ]]; then
      echo "Project directory does not exist: $project_dir" >&2
      exit 1
    fi
    project_dir="$(cd "$project_dir" && pwd -P)"
  fi

  if [[ "$install_all" == false && ${#skills[@]} -eq 0 && ${#agents[@]} -eq 0 && "$install_all_agents" == false ]]; then
    echo "Choose --agent, --all-agents, --skill, or --all for a local install." >&2
    exit 1
  fi

  if [[ "$install_all" == true || ${#skills[@]} -gt 0 ]]; then
    if [[ "$wrapper" == "codex" || "$wrapper" == "cursor" ]]; then
      if [[ -n "$project_dir" ]]; then
        if [[ "$wrapper" == "codex" ]]; then
          echo "Codex local skill installation target: $project_dir/.agents/skills"
        else
          echo "Cursor local skill installation target: $project_dir/.cursor/skills"
        fi
      else
        if [[ "$wrapper" == "codex" ]]; then
          echo "Codex local skill installation target: $HOME/.agents/skills"
        else
          echo "Cursor local skill installation target: $HOME/.cursor/skills"
        fi
      fi
    elif [[ "$wrapper" == "none" ]]; then
      echo "Local skill installation target: $WORKSHOP_TARGET_DIR/skills"
    else
      echo "Local skill installation target: $WORKSHOP_TARGET_DIR/skills (wrapper hint: $wrapper)"
    fi
    install_local_skills
  fi

  if [[ "$install_all_agents" == true || ${#agents[@]} -gt 0 ]]; then
    if [[ "$install_all_agents" == true ]]; then
      while IFS= read -r agent_name; do
        [[ -n "$agent_name" ]] && agents+=("$agent_name")
      done < <(list_local_agents)
    fi
    if [[ "$wrapper" == "codex" && -z "$project_dir" ]]; then
      echo "Local Codex agent installation target: $CODEX_HOME/agents"
    elif [[ "$wrapper" == "cursor" && -z "$project_dir" ]]; then
      echo "Local Cursor agent installation target: $HOME/.cursor/agents"
    else
      echo "Local agent installation project: $project_dir"
    fi
    install_local_agents "$project_dir" "${agents[@]}"
  fi
  exit 0
fi

echo "Unsupported install source: $source" >&2
show_help >&2
exit 1
