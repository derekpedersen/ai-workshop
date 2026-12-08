#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

report_dir="${CI_REPORTS_DIR:-reports}"
mkdir -p "$report_dir"
junit_file="$report_dir/junit-smoke-local.xml"
failures=0
failure_messages=()

xml_escape() {
  local value="$1"
  value="${value//&/&amp;}"
  value="${value//</&lt;}"
  value="${value//>/&gt;}"
  value="${value//\"/&quot;}"
  printf '%s' "$value"
}

fail() {
  failures=$((failures + 1))
  failure_messages+=("$1")
  echo "FAIL: $1" >&2
}

pass() {
  echo "PASS: $1"
}

write_report() {
  if [[ "$failures" -eq 0 ]]; then
    cat >"$junit_file" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<testsuite name="local-lifecycle-smoke" tests="21" failures="0">
  <testcase classname="ci.smoke" name="specific skill lifecycle"/>
  <testcase classname="ci.smoke" name="all skills lifecycle"/>
  <testcase classname="ci.smoke" name="specific agent lifecycle"/>
  <testcase classname="ci.smoke" name="default agent project directory"/>
  <testcase classname="ci.smoke" name="default all agents project directory"/>
  <testcase classname="ci.smoke" name="interactive default project directory"/>
  <testcase classname="ci.smoke" name="test validator lifecycle"/>
  <testcase classname="ci.smoke" name="developer dependency lifecycle"/>
  <testcase classname="ci.smoke" name="shared dependency retention"/>
  <testcase classname="ci.smoke" name="all agents lifecycle"/>
  <testcase classname="ci.smoke" name="agent conflict safety"/>
  <testcase classname="ci.smoke" name="legacy adapter migration warning"/>
  <testcase classname="ci.smoke" name="canonical instructions conflict safety"/>
  <testcase classname="ci.smoke" name="modified agent preservation"/>
  <testcase classname="ci.smoke" name="headless argument validation"/>
  <testcase classname="ci.smoke" name="headless option errors"/>
  <testcase classname="ci.smoke" name="external assistant and project targeting"/>
  <testcase classname="ci.smoke" name="external base installation"/>
  <testcase classname="ci.smoke" name="interactive external specific skill"/>
  <testcase classname="ci.smoke" name="interactive all agents"/>
  <testcase classname="ci.smoke" name="isolated target cleanup"/>
</testsuite>
EOF
  else
    local failure_xml=""
    local message escaped_message
    for message in "${failure_messages[@]}"; do
      escaped_message="$(xml_escape "$message")"
      failure_xml+="  <testcase classname=\"ci.smoke\" name=\"${escaped_message}\"><failure message=\"${escaped_message}\"/></testcase>"
      failure_xml+=$'\n'
    done
    cat >"$junit_file" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<testsuite name="local-lifecycle-smoke" tests="21" failures="${failures}">
${failure_xml}</testsuite>
EOF
  fi
  echo "JUnit report written to: $junit_file"
}

tmp_root="$(mktemp -d)"
trap 'rm -rf "$tmp_root"' EXIT
export AI_WORKSHOP_TARGET_DIR="$tmp_root/workshop-target"
mkdir -p "$AI_WORKSHOP_TARGET_DIR"

skill_name="testing"
if ./install.sh --skill "$skill_name" >/dev/null &&
   [[ -d "$AI_WORKSHOP_TARGET_DIR/skills/$skill_name" ]] &&
   list_output="$(./list.sh --source local)" && grep -q "$skill_name" <<<"$list_output" &&
   ./uninstall.sh --source local --skill "$skill_name" >/dev/null &&
   [[ ! -e "$AI_WORKSHOP_TARGET_DIR/skills/$skill_name" ]]; then
  pass "Specific skill install/list/uninstall lifecycle"
else
  fail "Specific skill lifecycle failed"
fi

rm -rf "$AI_WORKSHOP_TARGET_DIR"
mkdir -p "$AI_WORKSHOP_TARGET_DIR"
if ./install.sh --source local --all >/dev/null &&
   [[ -d "$AI_WORKSHOP_TARGET_DIR/skills/testing" ]] &&
   [[ -d "$AI_WORKSHOP_TARGET_DIR/skills/code-review" ]] &&
   ./uninstall.sh --source local --all >/dev/null &&
   [[ -z "$(find "$AI_WORKSHOP_TARGET_DIR/skills" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]]; then
  pass "All-skills install/list/uninstall lifecycle"
else
  fail "All-skills lifecycle failed"
fi

agent_project="$tmp_root/agent-project"
mkdir -p "$agent_project"
if ./install.sh --source local --agent local-code-review --project-dir "$agent_project" >/dev/null &&
  [[ -f "$agent_project/.github/agents/reviewer.agent.md" ]] &&
  [[ -f "$agent_project/agents/reviewer/README.md" ]] &&
   [[ -d "$agent_project/skills/code-review" ]] &&
   agent_list_output="$(./list.sh --source agents --project-dir "$agent_project")" &&
  grep -q "reviewer" <<<"$agent_list_output" &&
  ./uninstall.sh --source local --agent reviewer --project-dir "$agent_project" >/dev/null &&
  [[ ! -e "$agent_project/.github/agents/reviewer.agent.md" ]] &&
  [[ ! -e "$agent_project/agents/reviewer/README.md" ]] &&
   [[ ! -e "$agent_project/skills/code-review" ]] &&
   [[ ! -e "$agent_project/.ai-workshop/installed-agents" ]]; then
  pass "Specific agent install/list/uninstall lifecycle"
else
  fail "Specific agent lifecycle failed"
fi

default_project="$tmp_root/default-project"
mkdir -p "$default_project"
if (cd "$default_project" && "$ROOT_DIR/install.sh" --agent reviewer >/dev/null) &&
   [[ -f "$default_project/.github/agents/reviewer.agent.md" ]] &&
   [[ -f "$default_project/skills/code-review/README.md" ]]; then
  pass "Agent install defaults to the current directory"
else
  fail "Agent install did not default to the current directory"
fi

default_all_project="$tmp_root/default-all-project"
mkdir -p "$default_all_project"
if (cd "$default_all_project" && "$ROOT_DIR/install.sh" --source local --all-agents >/dev/null) &&
   [[ -f "$default_all_project/.github/agents/developer.agent.md" ]] &&
   [[ -f "$default_all_project/.github/agents/reviewer.agent.md" ]] &&
   [[ -f "$default_all_project/.github/agents/test-validator.agent.md" ]]; then
  pass "All-agents install defaults to the current directory"
else
  fail "All-agents install did not default to the current directory"
fi

interactive_project="$tmp_root/interactive-project"
mkdir -p "$interactive_project"
if (cd "$interactive_project" && printf '2\n2\n1\n' | "$ROOT_DIR/install.sh" >/dev/null 2>&1) &&
   [[ -n "$(find "$interactive_project/.github/agents" -name '*.agent.md' -print -quit 2>/dev/null)" ]]; then
  pass "Interactive agent install defaults to the current directory"
else
  fail "Interactive agent install did not default to the current directory"
fi

all_agents_project="$tmp_root/all-agents-project"
mkdir -p "$all_agents_project"
if ./install.sh --source local --all-agents --project-dir "$all_agents_project" >/dev/null &&
  [[ -f "$all_agents_project/.github/agents/developer.agent.md" ]] &&
  [[ -f "$all_agents_project/agents/developer/README.md" ]] &&
  [[ -f "$all_agents_project/.github/agents/reviewer.agent.md" ]] &&
  [[ -f "$all_agents_project/agents/reviewer/README.md" ]] &&
  [[ -f "$all_agents_project/.github/agents/test-validator.agent.md" ]] &&
  [[ -f "$all_agents_project/agents/test-validator/README.md" ]] &&
   [[ -d "$all_agents_project/skills/testing" ]] &&
   ./uninstall.sh --source local --all-agents --project-dir "$all_agents_project" >/dev/null &&
  [[ ! -e "$all_agents_project/.github/agents/developer.agent.md" ]] &&
  [[ ! -e "$all_agents_project/agents/developer/README.md" ]] &&
  [[ ! -e "$all_agents_project/.github/agents/reviewer.agent.md" ]] &&
  [[ ! -e "$all_agents_project/agents/reviewer/README.md" ]] &&
  [[ ! -e "$all_agents_project/.github/agents/test-validator.agent.md" ]] &&
  [[ ! -e "$all_agents_project/agents/test-validator/README.md" ]] &&
   [[ ! -e "$all_agents_project/skills/testing" ]]; then
  pass "All-agents install/uninstall lifecycle"
else
  fail "All-agents lifecycle failed"
fi

validator_project="$tmp_root/validator-project"
mkdir -p "$validator_project"
if ./install.sh --source local --agent test-validator --project-dir "$validator_project" >/dev/null &&
  [[ -f "$validator_project/.github/agents/test-validator.agent.md" ]] &&
  [[ -f "$validator_project/agents/test-validator/README.md" ]] &&
   [[ -d "$validator_project/skills/testing" ]] &&
  ./list.sh --source agents --project-dir "$validator_project" | grep -q "test-validator" &&
  ./uninstall.sh --source local --agent test-validator --project-dir "$validator_project" >/dev/null &&
  [[ ! -e "$validator_project/.github/agents/test-validator.agent.md" ]] &&
  [[ ! -e "$validator_project/agents/test-validator/README.md" ]] &&
   [[ ! -e "$validator_project/skills/testing" ]]; then
  pass "Test validator install/list/uninstall lifecycle"
else
  fail "Test validator lifecycle failed"
fi

developer_project="$tmp_root/developer-project"
mkdir -p "$developer_project"
if ./install.sh --source local --agent developer --project-dir "$developer_project" >/dev/null &&
  [[ -f "$developer_project/.github/agents/developer.agent.md" ]] &&
  [[ -f "$developer_project/.github/agents/reviewer.agent.md" ]] &&
  [[ -f "$developer_project/.github/agents/test-validator.agent.md" ]] &&
  [[ -f "$developer_project/agents/developer/README.md" ]] &&
   [[ -f "$developer_project/agents/reviewer/README.md" ]] &&
   [[ -f "$developer_project/agents/test-validator/README.md" ]] &&
   [[ -d "$developer_project/skills/code-review" ]] &&
   [[ -d "$developer_project/skills/testing" ]] &&
  ./list.sh --source agents --project-dir "$developer_project" | grep -qx "developer" &&
  ./uninstall.sh --source local --agent developer --project-dir "$developer_project" >/dev/null &&
  [[ ! -e "$developer_project/.github/agents/developer.agent.md" ]] &&
  [[ ! -e "$developer_project/.github/agents/reviewer.agent.md" ]] &&
  [[ ! -e "$developer_project/.github/agents/test-validator.agent.md" ]] &&
   [[ ! -e "$developer_project/skills/code-review" ]] &&
   [[ ! -e "$developer_project/skills/testing" ]]; then
  pass "Developer dependency install/list/uninstall lifecycle"
else
  fail "Developer dependency lifecycle failed"
fi

shared_dependency_project="$tmp_root/shared-dependency-project"
mkdir -p "$shared_dependency_project"
if ./install.sh --source local --agent reviewer --project-dir "$shared_dependency_project" >/dev/null &&
  ./install.sh --source local --agent developer --project-dir "$shared_dependency_project" >/dev/null &&
  ./uninstall.sh --source local --agent developer --project-dir "$shared_dependency_project" >/dev/null &&
  [[ -f "$shared_dependency_project/.github/agents/reviewer.agent.md" ]] &&
   [[ -d "$shared_dependency_project/skills/code-review" ]] &&
  [[ ! -e "$shared_dependency_project/.github/agents/test-validator.agent.md" ]] &&
  [[ ! -e "$shared_dependency_project/.github/agents/developer.agent.md" ]] &&
   [[ ! -e "$shared_dependency_project/skills/testing" ]] &&
  ./uninstall.sh --source local --agent reviewer --project-dir "$shared_dependency_project" >/dev/null; then
  pass "Uninstall preserves independently installed dependencies"
else
  fail "Uninstall removed or retained the wrong shared dependencies"
fi

conflict_project="$tmp_root/conflict-project"
mkdir -p "$conflict_project/.github/agents"
printf '%s\n' "user-owned agent" > "$conflict_project/.github/agents/reviewer.agent.md"
if ./install.sh --source local --agent reviewer --project-dir "$conflict_project" >/dev/null 2>&1; then
  fail "Agent install unexpectedly replaced a conflicting project file"
elif grep -q "user-owned agent" "$conflict_project/.github/agents/reviewer.agent.md" &&
     [[ ! -e "$conflict_project/skills/code-review" ]]; then
  pass "Agent install conflict preserves existing project files"
else
  fail "Agent install conflict changed project contents"
fi

legacy_project="$tmp_root/legacy-project"
mkdir -p "$legacy_project/.github/agents"
printf '%s\n' "legacy reviewer adapter" > "$legacy_project/.github/agents/local-code-review.agent.md"
if ./install.sh --source local --agent reviewer --project-dir "$legacy_project" >/dev/null 2>&1; then
  fail "Canonical install unexpectedly created a duplicate alongside a legacy adapter"
elif grep -q "legacy reviewer adapter" "$legacy_project/.github/agents/local-code-review.agent.md" &&
     [[ ! -e "$legacy_project/.github/agents/reviewer.agent.md" ]] &&
     [[ ! -e "$legacy_project/skills/code-review" ]]; then
  pass "Legacy adapter blocks duplicate installation without changes"
else
  fail "Legacy adapter conflict changed project contents"
fi

instructions_conflict_project="$tmp_root/instructions-conflict-project"
mkdir -p "$instructions_conflict_project/agents/local/test-validator"
printf '%s\n' "user-owned instructions" > "$instructions_conflict_project/agents/local/test-validator/README.md"
if ./install.sh --source local --agent test-validator --project-dir "$instructions_conflict_project" >/dev/null 2>&1; then
  fail "Agent install unexpectedly replaced conflicting canonical instructions"
elif grep -q "user-owned instructions" "$instructions_conflict_project/agents/local/test-validator/README.md" &&
  [[ ! -e "$instructions_conflict_project/.github/agents/test-validator.agent.md" ]] &&
     [[ ! -e "$instructions_conflict_project/skills/testing" ]]; then
  pass "Canonical instructions conflict preserves existing project files"
else
  fail "Canonical instructions conflict changed project contents"
fi

modified_project="$tmp_root/modified-agent-project"
mkdir -p "$modified_project"
if ./install.sh --source local --agent reviewer --project-dir "$modified_project" >/dev/null &&
  printf '\nuser change\n' >> "$modified_project/.github/agents/reviewer.agent.md" &&
  printf '\nuser instructions change\n' >> "$modified_project/agents/reviewer/README.md" &&
  ./uninstall.sh --source local --agent reviewer --project-dir "$modified_project" >/dev/null 2>&1 &&
  grep -q "user change" "$modified_project/.github/agents/reviewer.agent.md" &&
  grep -q "user instructions change" "$modified_project/agents/reviewer/README.md" &&
   [[ ! -e "$modified_project/skills/code-review" ]]; then
  pass "Uninstall preserves modified agent files"
else
  fail "Uninstall did not preserve modified agent files"
fi

if ./install.sh --source invalid >/dev/null 2>&1; then
  fail "Invalid install source unexpectedly succeeded"
else
  pass "Invalid install source rejected"
fi

if ! ./install.sh --source local </dev/null >/dev/null 2>&1 &&
   ! ./install.sh --agent </dev/null >/dev/null 2>&1 &&
   ! ./install.sh --package golang --agent reviewer </dev/null >/dev/null 2>&1 &&
   ! ./install.sh --skill testing --all </dev/null >/dev/null 2>&1; then
  pass "Invalid headless options are rejected without prompting"
else
  fail "Invalid headless options were accepted"
fi

npx() {
  [[ "$*" == "$EXPECTED_NPX_ARGS" && "$(pwd -P)" == "$EXPECTED_NPX_DIR" ]]
}
export -f npx
external_project="$tmp_root/external-project"
mkdir -p "$external_project"
export EXPECTED_NPX_DIR="$(cd "$external_project" && pwd -P)"
export EXPECTED_NPX_ARGS='--yes skills add https://github.com/samber/cc-skills-golang --skill * --agent github-copilot --yes'
if ./install.sh --package golang --wrapper copilot --all --project-dir "$external_project" >/dev/null; then
  pass "External install targets the requested project and assistant"
else
  fail "External install did not target the requested project and assistant"
fi

export EXPECTED_NPX_ARGS='--yes skills add https://github.com/samber/cc-skills-golang --all'
if ./install.sh --package golang --all --project-dir "$external_project" >/dev/null; then
  pass "External base install delegates all skills to all assistants"
else
  fail "External base install did not delegate all skills"
fi

export EXPECTED_NPX_DIR="$(pwd -P)"
export EXPECTED_NPX_ARGS='--yes skills add https://github.com/samber/cc-skills-golang --skill golang-testing --agent github-copilot --yes'
if printf '1\n1\n2\n2\ngolang-testing\n' | ./install.sh >/dev/null 2>&1; then
  pass "Interactive external install selects one skill"
else
  fail "Interactive external install did not select one skill"
fi

interactive_all_project="$tmp_root/interactive-all-project"
mkdir -p "$interactive_all_project"
all_agents_choice="$(($(python3 "$ROOT_DIR/agents/manifest.py" list | wc -l) + 1))"
if (cd "$interactive_all_project" && printf '2\n2\n%s\n' "$all_agents_choice" | "$ROOT_DIR/install.sh" >/dev/null 2>&1) &&
   [[ -f "$interactive_all_project/.github/agents/developer.agent.md" ]] &&
   [[ -f "$interactive_all_project/.github/agents/reviewer.agent.md" ]] &&
   [[ -f "$interactive_all_project/.github/agents/test-validator.agent.md" ]]; then
  pass "Interactive install can select all agents"
else
  fail "Interactive install did not select all agents"
fi

if [[ -d "$AI_WORKSHOP_TARGET_DIR" ]]; then
  pass "Temporary lifecycle target remained available for validation"
else
  fail "Temporary lifecycle target disappeared"
fi

write_report
if [[ "$failures" -ne 0 ]]; then
  exit 1
fi

echo "Local lifecycle smoke test complete."
