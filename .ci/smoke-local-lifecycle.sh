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

run_interactive_with_input() {
  python3 - "$1" "$2" <<'PY'
import os
import signal
import subprocess
import sys

process = subprocess.Popen(
    [sys.argv[1]], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
    stderr=subprocess.STDOUT, start_new_session=True,
)
try:
    output, _ = process.communicate(input=sys.argv[2].encode(), timeout=120)
except subprocess.TimeoutExpired:
    os.killpg(process.pid, signal.SIGKILL)
    output, _ = process.communicate()
    sys.stderr.buffer.write(output)
    raise SystemExit("interactive install timed out")
if process.returncode:
    sys.stderr.buffer.write(output)
    raise SystemExit(process.returncode)
PY
}

write_report() {
  if [[ "$failures" -eq 0 ]]; then
    cat >"$junit_file" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<testsuite name="local-lifecycle-smoke" tests="65" failures="0">
  <testcase classname="ci.smoke" name="standalone agent bootstrap"/>
  <testcase classname="ci.smoke" name="curl interactive pipeline bootstrap"/>
  <testcase classname="ci.smoke" name="curl headless bootstrap"/>
  <testcase classname="ci.smoke" name="curl pipeline failure status"/>
  <testcase classname="ci.smoke" name="standalone native skill bootstrap"/>
  <testcase classname="ci.smoke" name="bootstrap failure cleanup"/>
  <testcase classname="ci.smoke" name="offline checkout and help"/>
  <testcase classname="ci.smoke" name="specific skill lifecycle"/>
  <testcase classname="ci.smoke" name="all skills lifecycle"/>
  <testcase classname="ci.smoke" name="specific agent lifecycle"/>
  <testcase classname="ci.smoke" name="default agent project directory"/>
  <testcase classname="ci.smoke" name="default all agents project directory"/>
  <testcase classname="ci.smoke" name="interactive default project directory"/>
  <testcase classname="ci.smoke" name="software-developer dependency lifecycle"/>
  <testcase classname="ci.smoke" name="shared dependency retention"/>
  <testcase classname="ci.smoke" name="all agents lifecycle"/>
  <testcase classname="ci.smoke" name="agent conflict safety"/>
  <testcase classname="ci.smoke" name="legacy adapter migration warning"/>
  <testcase classname="ci.smoke" name="canonical instructions conflict safety"/>
  <testcase classname="ci.smoke" name="modified agent preservation"/>
  <testcase classname="ci.smoke" name="headless argument validation"/>
  <testcase classname="ci.smoke" name="headless option errors"/>
  <testcase classname="ci.smoke" name="external assistant and project targeting"/>
  <testcase classname="ci.smoke" name="Vue upstream selection and targeting"/>
  <testcase classname="ci.smoke" name="external base installation"/>
  <testcase classname="ci.smoke" name="interactive external specific skill"/>
  <testcase classname="ci.smoke" name="interactive all agents"/>
  <testcase classname="ci.smoke" name="isolated target cleanup"/>
  <testcase classname="ci.smoke" name="agent generation and drift detection"/>
  <testcase classname="ci.smoke" name="missing helper detection"/>
  <testcase classname="ci.smoke" name="legacy thin adapter preservation"/>
  <testcase classname="ci.smoke" name="automatic agent directory discovery"/>
  <testcase classname="ci.smoke" name="all role artifacts generated"/>
  <testcase classname="ci.smoke" name="solutions architect lifecycle and alias rejection"/>
  <testcase classname="ci.smoke" name="legacy architect preservation"/>
  <testcase classname="ci.smoke" name="product manager architect lifecycle"/>
  <testcase classname="ci.smoke" name="shared architect retention"/>
  <testcase classname="ci.smoke" name="generated plan handoff guidance"/>
  <testcase classname="ci.smoke" name="johnny 5 agent lifecycle"/>
  <testcase classname="ci.smoke" name="johnny 5 shared helper retention"/>
  <testcase classname="ci.smoke" name="combined agent and reference installation"/>
  <testcase classname="ci.smoke" name="standalone reference shorthand and wrapper override"/>
  <testcase classname="ci.smoke" name="combined install option validation"/>
  <testcase classname="ci.smoke" name="combined install failure reporting"/>
  <testcase classname="ci.smoke" name="combined agent conflict preflight"/>
  <testcase classname="ci.smoke" name="reference package delegation"/>
  <testcase classname="ci.smoke" name="wrapper only defaults"/>
  <testcase classname="ci.smoke" name="selected packages default agents"/>
  <testcase classname="ci.smoke" name="empty and multiple selections"/>
  <testcase classname="ci.smoke" name="claude generated format"/>
  <testcase classname="ci.smoke" name="single-format agent installs and aggregate listing"/>
  <testcase classname="ci.smoke" name="Claude harness exclusivity and duplicate listing"/>
  <testcase classname="ci.smoke" name="Codex project skill lifecycle"/>
  <testcase classname="ci.smoke" name="Codex user skill modified-file preservation"/>
  <testcase classname="ci.smoke" name="Codex project agent lifecycle and combined install"/>
  <testcase classname="ci.smoke" name="Codex combined agent and external package install"/>
  <testcase classname="ci.smoke" name="Codex user agent modified-file preservation"/>
  <testcase classname="ci.smoke" name="Cursor project skill lifecycle"/>
  <testcase classname="ci.smoke" name="Cursor user skill modified-file preservation"/>
  <testcase classname="ci.smoke" name="Cursor project agent lifecycle and coexistence"/>
  <testcase classname="ci.smoke" name="Cursor combined agent install scope"/>
  <testcase classname="ci.smoke" name="Cursor user agent modified-file preservation"/>
  <testcase classname="ci.smoke" name="claude shared helper retention"/>
  <testcase classname="ci.smoke" name="claude conflict safety"/>
  <testcase classname="ci.smoke" name="claude modified agent preservation"/>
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
<testsuite name="local-lifecycle-smoke" tests="65" failures="${failures}">
${failure_xml}</testsuite>
EOF
  fi
  echo "JUnit report written to: $junit_file"
}

tmp_root="$(mktemp -d)"
trap 'rm -rf "$tmp_root"' EXIT
export AI_WORKSHOP_TARGET_DIR="$tmp_root/workshop-target"
mkdir -p "$AI_WORKSHOP_TARGET_DIR"

bootstrap_root="$tmp_root/bootstrap"
mkdir -p "$bootstrap_root/tmp" "$bootstrap_root/standalone" "$bootstrap_root/agent-project" \
  "$bootstrap_root/interactive-project" "$bootstrap_root/curl-project" \
  "$bootstrap_root/skill-project" "$bootstrap_root/checkout-project"
tar -czf "$bootstrap_root/workshop.tar.gz" --exclude .git -C "$ROOT_DIR" .
cp "$ROOT_DIR/install.sh" "$bootstrap_root/standalone/install.sh"
export BOOTSTRAP_ARCHIVE="$bootstrap_root/workshop.tar.gz"
export BOOTSTRAP_INSTALLER="$ROOT_DIR/install.sh"
curl() {
  if [[ "${BOOTSTRAP_CURL_FAIL:-}" == 1 ]]; then
    return 1
  fi
  case "$2" in
    https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh)
      cat "$BOOTSTRAP_INSTALLER"
      ;;
    https://github.com/derekpedersen/ai-workshop/archive/refs/heads/main.tar.gz)
      cp "$BOOTSTRAP_ARCHIVE" "$4"
      ;;
    *) return 1 ;;
  esac
}
export -f curl

if (cd "$bootstrap_root/agent-project" && TMPDIR="$bootstrap_root/tmp" bash "$bootstrap_root/standalone/install.sh" --source local --agents software-developer --wrapper cursor --project-dir . >/dev/null) &&
   [[ -f "$bootstrap_root/agent-project/.cursor/agents/software-developer.md" && -f "$bootstrap_root/agent-project/.cursor/agents/code-reviewer.md" ]] &&
   [[ -z "$(ls -A "$bootstrap_root/tmp")" ]]; then
  pass "Standalone agent bootstrap preserves the project and cleans up"
else
  fail "Standalone agent bootstrap or cleanup failed"
fi

if BOOTSTRAP_ROOT="$bootstrap_root" python3 - <<'PY'
import errno
import os
import pty
import select
import signal
import sys
import time

root = os.environ["BOOTSTRAP_ROOT"]
pid, master = pty.fork()
if pid == 0:
    os.chdir(os.path.join(root, "interactive-project"))
    command = (
        "set -o pipefail; "
        "curl -fsSL https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh "
        f"| TMPDIR={root}/tmp bash -s --"
    )
    os.execv("/bin/bash", ["bash", "-c", command])

os.write(master, b"2\n2\n1\n1\n")
output = bytearray()
deadline = time.monotonic() + 45
while True:
     if time.monotonic() > deadline:
         os.kill(pid, signal.SIGKILL)
         os.waitpid(pid, 0)
         raise SystemExit("interactive curl pipeline timed out")
     ready, _, _ = select.select([master], [], [], 1)
     if not ready:
         continue
     try:
         chunk = os.read(master, 4096)
     except OSError as error:
         if error.errno == errno.EIO:
             break
         raise
     if not chunk:
         break
     output.extend(chunk)
_, status = os.waitpid(pid, 0)
if not os.waitstatus_to_exitcode(status):
     agent_dir = os.path.join(root, "interactive-project", ".github", "agents")
     if not any(name.endswith(".agent.md") for name in os.listdir(agent_dir)):
         raise SystemExit("interactive curl pipeline did not install selected agent")
     if os.listdir(os.path.join(root, "tmp")):
         raise SystemExit("interactive curl pipeline did not clean temporary files")
     raise SystemExit(0)
sys.stderr.buffer.write(output)
raise SystemExit(os.waitstatus_to_exitcode(status))
PY
then
   pass "Direct curl pipeline supports interactive terminal input"
else
   fail "Direct curl pipeline failed to preserve interactive input or cleanup"
fi

if (cd "$bootstrap_root/curl-project" &&
    curl -fsSL https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh |
      TMPDIR="$bootstrap_root/tmp" bash -s -- --source local --agents software-developer --wrapper cursor --project-dir . >/dev/null) &&
   [[ -f "$bootstrap_root/curl-project/.cursor/agents/software-developer.md" ]] &&
   [[ -z "$(ls -A "$bootstrap_root/tmp")" ]]; then
  pass "Direct curl pipeline supports headless arguments"
else
  fail "Direct curl pipeline failed to preserve headless arguments or cleanup"
fi

if (BOOTSTRAP_CURL_FAIL=1 curl -fsSL https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh |
    bash -s -- --source local --agents software-developer --wrapper cursor --project-dir . >/dev/null 2>&1); then
  fail "Direct curl pipeline hid a download failure"
else
  pass "Direct curl pipeline preserves download failure status"
fi

if TMPDIR="$bootstrap_root/tmp" bash "$bootstrap_root/standalone/install.sh" --source local --skills code-review --wrapper codex --project-dir "$bootstrap_root/skill-project" >/dev/null &&
   [[ -f "$bootstrap_root/skill-project/.agents/skills/code-review/SKILL.md" ]] &&
   [[ -z "$(ls -A "$bootstrap_root/tmp")" ]]; then
  pass "Standalone bootstrap installs native skills"
else
  fail "Standalone native skill bootstrap or cleanup failed"
fi

printf 'not an archive\n' > "$bootstrap_root/invalid.tar.gz"
tar -czf "$bootstrap_root/incomplete.tar.gz" -C "$bootstrap_root" standalone
printf 'keep\n' > "$bootstrap_root/agent-project/keep.txt"
if ! BOOTSTRAP_CURL_FAIL=1 TMPDIR="$bootstrap_root/tmp" bash "$bootstrap_root/standalone/install.sh" --source local --agents software-developer >/dev/null 2>&1 &&
   ! BOOTSTRAP_ARCHIVE="$bootstrap_root/invalid.tar.gz" TMPDIR="$bootstrap_root/tmp" bash "$bootstrap_root/standalone/install.sh" --source local --agents software-developer >/dev/null 2>&1 &&
  ! BOOTSTRAP_ARCHIVE="$bootstrap_root/incomplete.tar.gz" TMPDIR="$bootstrap_root/tmp" bash "$bootstrap_root/standalone/install.sh" --source local --agents software-developer >/dev/null 2>&1 &&
   ! TMPDIR="$bootstrap_root/tmp" bash "$bootstrap_root/standalone/install.sh" --source local --agents invalid-agent --project-dir "$bootstrap_root/agent-project" >/dev/null 2>&1 &&
   [[ "$(cat "$bootstrap_root/agent-project/keep.txt")" == keep ]] &&
   [[ -f "$bootstrap_root/agent-project/.cursor/agents/software-developer.md" ]] &&
   [[ -z "$(ls -A "$bootstrap_root/tmp")" ]]; then
  pass "Bootstrap failures preserve user files and clean up"
else
  fail "Bootstrap failure handling or cleanup failed"
fi

if BOOTSTRAP_CURL_FAIL=1 bash "$bootstrap_root/standalone/install.sh" --help >/dev/null &&
  BOOTSTRAP_CURL_FAIL=1 bash "$ROOT_DIR/install.sh" --source local --skills code-review --wrapper cursor --project-dir "$bootstrap_root/checkout-project" >/dev/null &&
  [[ -f "$bootstrap_root/checkout-project/.cursor/skills/code-review/SKILL.md" ]] &&
   [[ -z "$(ls -A "$bootstrap_root/tmp")" ]]; then
  pass "Standalone help and checkout mode work offline"
else
  fail "Standalone help or checkout mode unexpectedly required a download"
fi
unset -f curl
unset BOOTSTRAP_ARCHIVE BOOTSTRAP_INSTALLER

generator_project="$tmp_root/generator-project"
mkdir -p "$generator_project/.github" "$generator_project/.claude" "$generator_project/.codex" "$generator_project/.cursor"
cp -R agents skills "$generator_project/"
cp -R .github/agents "$generator_project/.github/"
cp -R .claude/agents "$generator_project/.claude/"
cp -R .codex/agents "$generator_project/.codex/"
cp -R .cursor/agents "$generator_project/.cursor/"
if python3 "$generator_project/agents/manifest.py" generate --check >/dev/null &&
  printf '\nGeneration test guidance\n' >> "$generator_project/agents/code-reviewer/README.md" &&
   ! python3 "$generator_project/agents/manifest.py" generate --check >/dev/null 2>&1 &&
   rm "$generator_project/.github/agents/software-developer.agent.md" &&
  rm "$generator_project/.claude/agents/software-developer.md" &&
   python3 "$generator_project/agents/manifest.py" generate >/dev/null &&
   python3 "$generator_project/agents/manifest.py" validate >/dev/null &&
  grep -q 'Generation test guidance' "$generator_project/.github/agents/code-reviewer.agent.md" &&
  grep -q 'Generation test guidance' "$generator_project/.claude/agents/code-reviewer.md" &&
  [[ -f "$generator_project/.github/agents/software-developer.agent.md" && -f "$generator_project/.claude/agents/software-developer.md" ]]; then
  pass "Agent generation detects source drift and recreates missing artifacts"
else
  fail "Agent generation or drift detection failed"
fi

if grep -Fq '.ai-workshop/plans/' .github/agents/solutions-architect.agent.md &&
   grep -Fq 'ordered phase files' .github/agents/solutions-architect.agent.md &&
   grep -Fq 'YYYY_MM_DD_HHMMSS_<lowercase-kebab-slug>.md' .github/agents/solutions-architect.agent.md &&
   grep -Fq 'Product Manager brief' .github/agents/solutions-architect.agent.md &&
   grep -Fq 'mkdir -p' .github/agents/solutions-architect.agent.md &&
   grep -Fq 'Task ID: <UUIDv4>' .github/agents/solutions-architect.agent.md &&
   grep -Fq 'Return only the plan link' .github/agents/solutions-architect.agent.md &&
   grep -Fq '# Security review' .github/agents/solutions-architect.agent.md &&
   grep -Fq '# Security review' .github/agents/software-developer.agent.md &&
   grep -Fq 'reuse the supplied UUIDv4' .github/agents/code-reviewer.agent.md &&
   grep -Fq 'Task ID: Not provided' .github/agents/code-reviewer.agent.md &&
   grep -Fq '## Review' .github/agents/code-reviewer.agent.md &&
   grep -Fq '## Validation' .github/agents/code-reviewer.agent.md &&
   grep -Fq '## Report' .github/agents/code-reviewer.agent.md &&
   grep -Fq 'Create exactly one Markdown report' .github/agents/code-reviewer.agent.md &&
   grep -Fq 'Never overwrite an existing plan' .github/agents/solutions-architect.agent.md &&
   grep -Fq 'Only create or update the current task' .github/agents/solutions-architect.agent.md &&
   grep -Fq 'wait for explicit user approval' .github/agents/software-developer.agent.md &&
   grep -Fq 'record blockers' .github/agents/software-developer.agent.md &&
   grep -Fq 'Share the plan links' .github/agents/product-manager.agent.md; then
  pass "Generated agents contain the scoped plan handoff guidance"
else
  fail "Generated plan handoff guidance is incomplete"
fi

discovered_project="$tmp_root/discovered-project"
mkdir -p "$generator_project/agents/sample-role" "$discovered_project"
cp install.sh list.sh uninstall.sh "$generator_project/"
printf '# Sample Role\n\nUse this role for discovery tests.\n' > "$generator_project/agents/sample-role/README.md"
if ! python3 "$generator_project/agents/manifest.py" generate --check >/dev/null 2>&1 &&
   python3 "$generator_project/agents/manifest.py" generate >/dev/null &&
   python3 "$generator_project/agents/manifest.py" validate >/dev/null &&
   grep -q 'Use this role for discovery tests.' "$generator_project/.github/agents/sample-role.agent.md" &&
  grep -q 'Use this role for discovery tests.' "$generator_project/.claude/agents/sample-role.md" &&
   "$generator_project/install.sh" --agents sample-role --project-dir "$discovered_project" >/dev/null &&
  "$generator_project/list.sh" --source agents --wrapper copilot --project-dir "$discovered_project" | grep -qx 'sample-role' &&
   "$generator_project/uninstall.sh" --source local --agents sample-role --project-dir "$discovered_project" >/dev/null &&
   [[ ! -e "$discovered_project/.github/agents/sample-role.agent.md" ]]; then
  pass "New role directories generate and support the agent lifecycle"
else
  fail "Automatic role discovery or lifecycle failed"
fi

role_artifacts_complete=true
for role_readme in agents/*/README.md; do
  role_dir="${role_readme%/README.md}"
  role_id="${role_dir##*/}"
  if [[ ! -f ".github/agents/$role_id.agent.md" || ! -f ".claude/agents/$role_id.md" || ! -f ".codex/agents/$role_id.toml" || ! -f ".cursor/agents/$role_id.md" ]]; then
    role_artifacts_complete=false
  fi
done
if [[ "$role_artifacts_complete" == true ]] && python3 agents/manifest.py generate --check >/dev/null; then
  pass "Every role has a current generated agent"
else
  fail "A role is missing its generated agent"
fi

solutions_project="$tmp_root/solutions-architect-project"
mkdir -p "$solutions_project"
if ! ./install.sh --source local --agents architect --project-dir "$solutions_project" >/dev/null 2>&1 &&
   ! ./uninstall.sh --source local --agents architect --project-dir "$solutions_project" >/dev/null 2>&1 &&
   ./install.sh --source local --agents solutions-architect --project-dir "$solutions_project" >/dev/null &&
   [[ -f "$solutions_project/.github/agents/solutions-architect.agent.md" ]] &&
   [[ ! -e "$solutions_project/.github/agents/architect.agent.md" && ! -e "$solutions_project/skills" ]] &&
   grep -q 'Do not ask generic openers' "$solutions_project/.github/agents/solutions-architect.agent.md" &&
  ./list.sh --source agents --wrapper copilot --project-dir "$solutions_project" | grep -qx 'solutions-architect' &&
   ./uninstall.sh --source local --agents solutions-architect --project-dir "$solutions_project" >/dev/null &&
   [[ ! -e "$solutions_project/.github/agents/solutions-architect.agent.md" ]]; then
  pass "Solutions Architect installs and removes; the old alias is rejected"
else
  fail "Solutions Architect lifecycle or alias rejection failed"
fi

legacy_architect_project="$tmp_root/legacy-architect-project"
mkdir -p "$legacy_architect_project/.github/agents" "$legacy_architect_project/.ai-workshop/installed-agents"
printf '%s\n' 'custom legacy architect' > "$legacy_architect_project/.github/agents/architect.agent.md"
printf '%s\n' 'legacy ownership' > "$legacy_architect_project/.ai-workshop/installed-agents/architect.agent"
printf '%s\n' 'legacy direct install' > "$legacy_architect_project/.ai-workshop/installed-agents/architect.direct"
if ./list.sh --source agents --wrapper copilot --project-dir "$legacy_architect_project" | grep -q 'solutions-architect (legacy install;' &&
  ! ./install.sh --source local --agents solutions-architect --project-dir "$legacy_architect_project" >/dev/null 2>&1 &&
  ! ./uninstall.sh --source local --agents solutions-architect --project-dir "$legacy_architect_project" >/dev/null 2>&1 &&
   grep -qx 'custom legacy architect' "$legacy_architect_project/.github/agents/architect.agent.md" &&
   grep -qx 'legacy ownership' "$legacy_architect_project/.ai-workshop/installed-agents/architect.agent" &&
   grep -qx 'legacy direct install' "$legacy_architect_project/.ai-workshop/installed-agents/architect.direct" &&
   [[ ! -e "$legacy_architect_project/.github/agents/solutions-architect.agent.md" ]]; then
  pass "Legacy Architect files and ownership markers are preserved"
else
  fail "Legacy Architect migration did not preserve existing files"
fi

missing_helper_project="$tmp_root/missing-helper-project"
mkdir -p "$missing_helper_project/.github/agents"
cp .github/agents/software-developer.agent.md "$missing_helper_project/.github/agents/"
cp .github/agents/code-reviewer.agent.md "$missing_helper_project/.github/agents/"
cp .github/agents/product-manager.agent.md "$missing_helper_project/.github/agents/"
if missing_helper_output="$(./list.sh --source agents --wrapper copilot --project-dir "$missing_helper_project")" &&
  grep -q 'software-developer (incomplete package)' <<<"$missing_helper_output" &&
  grep -q 'product-manager (incomplete package)' <<<"$missing_helper_output"; then
  pass "Agent listing detects missing helper agents"
else
  fail "Agent listing did not detect missing helper agents"
fi

thin_adapter_project="$tmp_root/thin-adapter-project"
mkdir -p "$thin_adapter_project/.github/agents" "$thin_adapter_project/agents/code-reviewer"
printf '%s\n' 'Read agents/code-reviewer/README.md' > "$thin_adapter_project/.github/agents/code-reviewer.agent.md"
printf '%s\n' 'Existing role guidance' > "$thin_adapter_project/agents/code-reviewer/README.md"
if ./list.sh --source agents --wrapper copilot --project-dir "$thin_adapter_project" | grep -q 'code-reviewer (legacy install;' &&
   ! ./install.sh --source local --agents code-reviewer --project-dir "$thin_adapter_project" >/dev/null 2>&1 &&
   grep -q 'Existing role guidance' "$thin_adapter_project/agents/code-reviewer/README.md" &&
   grep -q 'Read agents/code-reviewer/README.md' "$thin_adapter_project/.github/agents/code-reviewer.agent.md"; then
  pass "Legacy thin adapters are reported and preserved"
else
  fail "Legacy thin adapter detection or preservation failed"
fi

skill_name="code-review"
if ./install.sh --skills "$skill_name" >/dev/null &&
   [[ -d "$AI_WORKSHOP_TARGET_DIR/skills/$skill_name" ]] &&
   list_output="$(./list.sh --source local)" && grep -q "$skill_name" <<<"$list_output" &&
   ./uninstall.sh --source local --skills "$skill_name" >/dev/null &&
   [[ ! -e "$AI_WORKSHOP_TARGET_DIR/skills/$skill_name" ]]; then
  pass "Specific skill install/list/uninstall lifecycle"
else
  fail "Specific skill lifecycle failed"
fi

rm -rf "$AI_WORKSHOP_TARGET_DIR"
mkdir -p "$AI_WORKSHOP_TARGET_DIR"
if ./install.sh --source local --skills code-review >/dev/null &&
   [[ -d "$AI_WORKSHOP_TARGET_DIR/skills/code-review" ]] &&
   [[ -d "$AI_WORKSHOP_TARGET_DIR/skills/code-review" ]] &&
  [[ ! -e "$AI_WORKSHOP_TARGET_DIR/skills/golang" && ! -e "$AI_WORKSHOP_TARGET_DIR/skills/docker" ]] &&
  ! ./install.sh --source local --skills golang >/dev/null 2>&1 &&
   ./uninstall.sh --source local --skills code-review >/dev/null &&
   [[ -z "$(find "$AI_WORKSHOP_TARGET_DIR/skills" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]]; then
  pass "All-skills install/list/uninstall lifecycle"
else
  fail "All-skills lifecycle failed"
fi

agent_project="$tmp_root/agent-project"
mkdir -p "$agent_project"
cd "$agent_project"
git init -q
printf 'node_modules/\n' > .gitignore
cd "$ROOT_DIR"
if ./install.sh --source local --agents local-code-review --project-dir "$agent_project" >/dev/null &&
  [[ -f "$agent_project/.github/agents/code-reviewer.agent.md" ]] &&
  [[ ! -e "$agent_project/agents" && ! -e "$agent_project/skills" ]] &&
  grep -q '^# Code Review' "$agent_project/.github/agents/code-reviewer.agent.md" &&
  agent_list_output="$(./list.sh --source agents --wrapper copilot --project-dir "$agent_project")" &&
  grep -q "code-reviewer" <<<"$agent_list_output" &&
  grep -Fxq 'node_modules/' "$agent_project/.gitignore" &&
  grep -Fxq '/.ai-workshop/' "$agent_project/.gitignore" &&
  ./uninstall.sh --source local --agents code-reviewer --project-dir "$agent_project" >/dev/null &&
  [[ ! -e "$agent_project/.github/agents/code-reviewer.agent.md" ]] &&
  [[ ! -e "$agent_project/agents/code-reviewer/README.md" ]] &&
   [[ ! -e "$agent_project/skills/code-review" ]] &&
   [[ ! -e "$agent_project/.ai-workshop/installed-agents" ]]; then
  pass "Specific agent install/list/uninstall lifecycle"
else
  fail "Specific agent lifecycle failed"
fi

nested_git_root="$tmp_root/nested-git-root"
nested_project="$nested_git_root/apps/demo"
mkdir -p "$nested_project"
cd "$nested_git_root"
git init -q
printf 'dist/\n' > .gitignore
printf 'node_modules/\n' > "$nested_project/.gitignore"
cd "$ROOT_DIR"
if ./install.sh --source local --agents code-reviewer --project-dir "$nested_project" >/dev/null &&
  grep -Fxq 'dist/' "$nested_git_root/.gitignore" &&
  grep -Fxq '/.ai-workshop/' "$nested_git_root/.gitignore" &&
  grep -Fxq 'node_modules/' "$nested_project/.gitignore" &&
  grep -Fxq '/.ai-workshop/' "$nested_project/.gitignore"; then
  pass "Agent install ignores .ai-workshop at project and repository roots"
else
  fail "Agent install gitignore preservation failed"
fi

default_project="$tmp_root/default-project"
mkdir -p "$default_project"
if (cd "$default_project" && "$ROOT_DIR/install.sh" --agents code-reviewer >/dev/null) &&
   [[ -f "$default_project/.github/agents/code-reviewer.agent.md" ]] &&
  [[ ! -e "$default_project/skills" ]]; then
  pass "Agent install defaults to the current directory"
else
  fail "Agent install did not default to the current directory"
fi

default_all_project="$tmp_root/default-all-project"
mkdir -p "$default_all_project"
if (cd "$default_all_project" && "$ROOT_DIR/install.sh" --source local --agents product-manager solutions-architect software-developer johnny-5-alive code-reviewer >/dev/null) &&
   [[ -f "$default_all_project/.github/agents/software-developer.agent.md" ]] &&
   [[ -f "$default_all_project/.github/agents/code-reviewer.agent.md" ]] &&
  [[ -f "$default_all_project/.github/agents/solutions-architect.agent.md" ]]; then
  pass "All-agents install defaults to the current directory"
else
  fail "All-agents install did not default to the current directory"
fi

interactive_project="$tmp_root/interactive-project"
mkdir -p "$interactive_project"
if (cd "$interactive_project" && run_interactive_with_input "$ROOT_DIR/install.sh" $'2\n2\n1\n1\n') &&
   [[ -n "$(find "$interactive_project/.github/agents" -name '*.agent.md' -print -quit 2>/dev/null)" ]]; then
  pass "Interactive agent install defaults to the current directory"
else
  fail "Interactive agent install did not default to the current directory"
fi

all_agents_project="$tmp_root/all-agents-project"
mkdir -p "$all_agents_project"
if ./install.sh --source local --agents product-manager solutions-architect software-developer johnny-5-alive code-reviewer --project-dir "$all_agents_project" >/dev/null &&
  [[ -f "$all_agents_project/.github/agents/johnny-5-alive.agent.md" ]] &&
  [[ -f "$all_agents_project/.github/agents/solutions-architect.agent.md" ]] &&
  [[ -f "$all_agents_project/.github/agents/product-manager.agent.md" ]] &&
  [[ -f "$all_agents_project/.github/agents/software-developer.agent.md" ]] &&
  [[ -f "$all_agents_project/.github/agents/code-reviewer.agent.md" ]] &&
  [[ ! -e "$all_agents_project/agents" && ! -e "$all_agents_project/skills" ]] &&
   ./uninstall.sh --source local --agents product-manager solutions-architect software-developer johnny-5-alive code-reviewer --project-dir "$all_agents_project" >/dev/null &&
  [[ ! -e "$all_agents_project/.github/agents/johnny-5-alive.agent.md" ]] &&
  [[ ! -e "$all_agents_project/.github/agents/software-developer.agent.md" ]] &&
  [[ ! -e "$all_agents_project/.github/agents/solutions-architect.agent.md" ]] &&
  [[ ! -e "$all_agents_project/.github/agents/product-manager.agent.md" ]] &&
  [[ ! -e "$all_agents_project/agents/software-developer/README.md" ]] &&
  [[ ! -e "$all_agents_project/.github/agents/code-reviewer.agent.md" ]] &&
  [[ ! -e "$all_agents_project/agents/code-reviewer/README.md" ]] &&
   [[ ! -e "$all_agents_project/skills/code-review" ]]; then
  pass "All-agents install/uninstall lifecycle"
else
  fail "All-agents lifecycle failed"
fi

developer_project="$tmp_root/developer-project"
mkdir -p "$developer_project"
if ./install.sh --source local --agents software-developer --project-dir "$developer_project" >/dev/null &&
  [[ -f "$developer_project/.github/agents/software-developer.agent.md" ]] &&
  [[ -f "$developer_project/.github/agents/solutions-architect.agent.md" ]] &&
  [[ -f "$developer_project/.github/agents/code-reviewer.agent.md" ]] &&
  [[ ! -e "$developer_project/agents" && ! -e "$developer_project/skills" ]] &&
  grep -q '^## Discovery$' "$developer_project/.github/agents/software-developer.agent.md" &&
  grep -q '^## Execution$' "$developer_project/.github/agents/software-developer.agent.md" &&
  grep -q '^## Completion$' "$developer_project/.github/agents/software-developer.agent.md" &&
  grep -q '^## Handoff$' "$developer_project/.github/agents/software-developer.agent.md" &&
  grep -Fq 'agents: ["Code Reviewer", "Solutions Architect"]' "$developer_project/.github/agents/software-developer.agent.md" &&
  ./list.sh --source agents --wrapper copilot --project-dir "$developer_project" | grep -qx "software-developer" &&
  ./uninstall.sh --source local --agents software-developer --project-dir "$developer_project" >/dev/null &&
  [[ ! -e "$developer_project/.github/agents/software-developer.agent.md" ]] &&
  [[ ! -e "$developer_project/.github/agents/solutions-architect.agent.md" ]] &&
  [[ ! -e "$developer_project/.github/agents/code-reviewer.agent.md" ]] &&
   [[ ! -e "$developer_project/skills/code-review" ]]; then
  pass "Developer dependency install/list/uninstall lifecycle"
else
  fail "Software Developer dependency lifecycle failed"
fi

johnny_project="$tmp_root/johnny-project"
mkdir -p "$johnny_project"
if ./install.sh --source local --agents johnny-5-alive --project-dir "$johnny_project" >/dev/null &&
   [[ -f "$johnny_project/.github/agents/johnny-5-alive.agent.md" ]] &&
   [[ -f "$johnny_project/.github/agents/software-developer.agent.md" ]] &&
   [[ -f "$johnny_project/.github/agents/product-manager.agent.md" ]] &&
   [[ -f "$johnny_project/.github/agents/solutions-architect.agent.md" ]] &&
   [[ -f "$johnny_project/.github/agents/code-reviewer.agent.md" ]] &&
  grep -Fq 'agents: ["Software Developer", "Product Manager", "Code Reviewer", "Solutions Architect"]' "$johnny_project/.github/agents/johnny-5-alive.agent.md" &&
   grep -Fq 'Scope Triage' "$johnny_project/.github/agents/johnny-5-alive.agent.md" &&
   grep -Fq 'Review-Fix Loop' "$johnny_project/.github/agents/johnny-5-alive.agent.md" &&
   grep -Fq 'wait for explicit user approval' "$johnny_project/.github/agents/johnny-5-alive.agent.md" &&
   grep -Fq 'Product Manager' "$johnny_project/.github/agents/johnny-5-alive.agent.md" &&
   grep -Fq '## Handoff' "$johnny_project/.github/agents/johnny-5-alive.agent.md" &&
   grep -Fq 'Use P1/P2 as the automatic-fix threshold.' "$johnny_project/.github/agents/johnny-5-alive.agent.md" &&
   grep -Fq 'Do not fix P3 findings' "$johnny_project/.github/agents/johnny-5-alive.agent.md" &&
   grep -Fq 'Do not modify unrelated user work or repeat a review-fix cycle without progress.' "$johnny_project/.github/agents/johnny-5-alive.agent.md" &&
  johnny_list="$(./list.sh --source agents --wrapper copilot --project-dir "$johnny_project")" &&
   grep -qx 'johnny-5-alive' <<<"$johnny_list" &&
   ./uninstall.sh --source local --agents johnny-5-alive --project-dir "$johnny_project" >/dev/null &&
   [[ ! -e "$johnny_project/.github/agents/johnny-5-alive.agent.md" ]] &&
   [[ ! -e "$johnny_project/.github/agents/software-developer.agent.md" ]] &&
   [[ ! -e "$johnny_project/.github/agents/product-manager.agent.md" ]] &&
   [[ ! -e "$johnny_project/.github/agents/solutions-architect.agent.md" ]] &&
   [[ ! -e "$johnny_project/.github/agents/code-reviewer.agent.md" ]]; then
  pass "Johnny-5 installs with its helpers and review policy"
else
  fail "Johnny-5 lifecycle or review policy failed"
fi

johnny_shared_project="$tmp_root/johnny-shared-project"
mkdir -p "$johnny_shared_project"
if ./install.sh --source local --agents johnny-5-alive --project-dir "$johnny_shared_project" >/dev/null &&
   ./install.sh --source local --agents software-developer --project-dir "$johnny_shared_project" >/dev/null &&
   ./uninstall.sh --source local --agents johnny-5-alive --project-dir "$johnny_shared_project" >/dev/null &&
   [[ -f "$johnny_shared_project/.github/agents/software-developer.agent.md" ]] &&
   [[ -f "$johnny_shared_project/.github/agents/solutions-architect.agent.md" ]] &&
   [[ -f "$johnny_shared_project/.github/agents/code-reviewer.agent.md" ]] &&
   ./uninstall.sh --source local --agents software-developer --project-dir "$johnny_shared_project" >/dev/null &&
   [[ ! -e "$johnny_shared_project/.github/agents/solutions-architect.agent.md" ]] &&
   [[ ! -e "$johnny_shared_project/.github/agents/code-reviewer.agent.md" ]]; then
  pass "Johnny-5 removal preserves Developer's shared helpers"
else
  fail "Johnny-5 shared helper retention failed"
fi

product_project="$tmp_root/product-project"
mkdir -p "$product_project"
if ./install.sh --source local --agents product-manager --project-dir "$product_project" >/dev/null &&
   [[ -f "$product_project/.github/agents/product-manager.agent.md" && -f "$product_project/.github/agents/solutions-architect.agent.md" ]] &&
   grep -Fq 'agents: ["Solutions Architect"]' "$product_project/.github/agents/product-manager.agent.md" &&
   grep -q 'Relay its focused questions to the user' "$product_project/.github/agents/product-manager.agent.md" &&
   grep -q 'Generate or reuse one UUIDv4 `Task ID`' "$product_project/.github/agents/product-manager.agent.md" &&
   grep -q '.ai-workshop/briefs/brief_' "$product_project/.github/agents/product-manager.agent.md" &&
   grep -q 'Return only the brief link' "$product_project/.github/agents/product-manager.agent.md" &&
   grep -q 'Share the plan links' "$product_project/.github/agents/product-manager.agent.md" &&
   grep -q 'return the focused questions to the parent' "$product_project/.github/agents/solutions-architect.agent.md" &&
  ./list.sh --source agents --wrapper copilot --project-dir "$product_project" | grep -qx 'product-manager' &&
   ./uninstall.sh --source local --agents product-manager --project-dir "$product_project" >/dev/null &&
   [[ ! -e "$product_project/.github/agents/product-manager.agent.md" && ! -e "$product_project/.github/agents/solutions-architect.agent.md" ]]; then
  pass "Product Manager installs and removes its architect dependency"
else
  fail "Product Manager architect lifecycle failed"
fi

shared_architect_project="$tmp_root/shared-architect-project"
mkdir -p "$shared_architect_project"
if ./install.sh --source local --agents software-developer --project-dir "$shared_architect_project" >/dev/null &&
   ./install.sh --source local --agents product-manager --project-dir "$shared_architect_project" >/dev/null &&
   ./uninstall.sh --source local --agents software-developer --project-dir "$shared_architect_project" >/dev/null &&
   [[ -f "$shared_architect_project/.github/agents/solutions-architect.agent.md" ]] &&
   ./uninstall.sh --source local --agents product-manager --project-dir "$shared_architect_project" >/dev/null &&
   [[ ! -e "$shared_architect_project/.github/agents/solutions-architect.agent.md" ]]; then
  pass "Shared architect remains until both parent agents are removed"
else
  fail "Shared architect retention failed"
fi

shared_dependency_project="$tmp_root/shared-dependency-project"
mkdir -p "$shared_dependency_project"
if ./install.sh --source local --agents code-reviewer --project-dir "$shared_dependency_project" >/dev/null &&
  ./install.sh --source local --agents software-developer --project-dir "$shared_dependency_project" >/dev/null &&
  ./uninstall.sh --source local --agents software-developer --project-dir "$shared_dependency_project" >/dev/null &&
  [[ -f "$shared_dependency_project/.github/agents/code-reviewer.agent.md" ]] &&
  [[ ! -e "$shared_dependency_project/.github/agents/software-developer.agent.md" ]] &&
   [[ ! -e "$shared_dependency_project/skills/code-review" ]] &&
  ./uninstall.sh --source local --agents code-reviewer --project-dir "$shared_dependency_project" >/dev/null; then
  pass "Uninstall preserves independently installed dependencies"
else
  fail "Uninstall removed or retained the wrong shared dependencies"
fi

conflict_project="$tmp_root/conflict-project"
mkdir -p "$conflict_project/.github/agents"
printf '%s\n' "user-owned agent" > "$conflict_project/.github/agents/code-reviewer.agent.md"
if ./install.sh --source local --agents code-reviewer --project-dir "$conflict_project" >/dev/null 2>&1; then
  fail "Agent install unexpectedly replaced a conflicting project file"
elif grep -q "user-owned agent" "$conflict_project/.github/agents/code-reviewer.agent.md" &&
     [[ ! -e "$conflict_project/skills/code-review" ]]; then
  pass "Agent install conflict preserves existing project files"
else
  fail "Agent install conflict changed project contents"
fi

legacy_project="$tmp_root/legacy-project"
mkdir -p "$legacy_project/.github/agents"
printf '%s\n' "legacy code-reviewer adapter" > "$legacy_project/.github/agents/local-code-review.agent.md"
if ./install.sh --source local --agents code-reviewer --project-dir "$legacy_project" >/dev/null 2>&1; then
  fail "Canonical install unexpectedly created a duplicate alongside a legacy adapter"
elif grep -q "legacy code-reviewer adapter" "$legacy_project/.github/agents/local-code-review.agent.md" &&
     [[ ! -e "$legacy_project/.github/agents/code-reviewer.agent.md" ]] &&
     [[ ! -e "$legacy_project/skills/code-review" ]]; then
  pass "Legacy adapter blocks duplicate installation without changes"
else
  fail "Legacy adapter conflict changed project contents"
fi

instructions_conflict_project="$tmp_root/instructions-conflict-project"
mkdir -p "$instructions_conflict_project/agents/local/code-reviewer"
printf '%s\n' "user-owned instructions" > "$instructions_conflict_project/agents/local/code-reviewer/README.md"
if ./install.sh --source local --agents code-reviewer --project-dir "$instructions_conflict_project" >/dev/null 2>&1; then
  fail "Agent install unexpectedly replaced conflicting canonical instructions"
elif grep -q "user-owned instructions" "$instructions_conflict_project/agents/local/code-reviewer/README.md" &&
  [[ ! -e "$instructions_conflict_project/.github/agents/code-reviewer.agent.md" ]] &&
     [[ ! -e "$instructions_conflict_project/skills/code-review" ]]; then
  pass "Canonical instructions conflict preserves existing project files"
else
  fail "Canonical instructions conflict changed project contents"
fi

modified_project="$tmp_root/modified-agent-project"
mkdir -p "$modified_project"
if ./install.sh --source local --agents code-reviewer --project-dir "$modified_project" >/dev/null &&
  printf '\nuser change\n' >> "$modified_project/.github/agents/code-reviewer.agent.md" &&
  ./uninstall.sh --source local --agents code-reviewer --project-dir "$modified_project" >/dev/null 2>&1 &&
  grep -q "user change" "$modified_project/.github/agents/code-reviewer.agent.md" &&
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
   ! ./install.sh --agents </dev/null >/dev/null 2>&1 &&
   ! ./install.sh --source external --skills golang --agents code-reviewer </dev/null >/dev/null 2>&1 &&
   ! ./install.sh --skills code-review </dev/null >/dev/null 2>&1; then
  pass "Invalid headless options are rejected without prompting"
else
  fail "Invalid headless options were accepted"
fi

npx() {
  if [[ -n "${COMBINED_NPX_LOG:-}" ]]; then
    printf '%s|%s\n' "$(pwd -P)" "$*" >> "$COMBINED_NPX_LOG"
    if [[ -n "${FAIL_NPX_REPO:-}" && "$*" == *"$FAIL_NPX_REPO"* ]]; then
      return 1
    fi
    return 0
  fi
  [[ "$*" == "$EXPECTED_NPX_ARGS" && "$(pwd -P)" == "$EXPECTED_NPX_DIR" ]]
}
export -f npx
external_project="$tmp_root/external-project"
mkdir -p "$external_project"
EXPECTED_NPX_DIR="$(cd "$external_project" && pwd -P)"
export EXPECTED_NPX_DIR
export EXPECTED_NPX_ARGS='--yes skills add https://github.com/samber/cc-skills-golang --skill * --agent github-copilot --yes'
if ./install.sh --source external --skills golang --wrapper copilot --project-dir "$external_project" >/dev/null; then
  pass "External install targets the requested project and assistant"
else
  fail "External install did not target the requested project and assistant"
fi

export EXPECTED_NPX_ARGS='--yes skills add https://github.com/samber/cc-skills-golang --all'
if ./install.sh --source external --skills golang --project-dir "$external_project" >/dev/null; then
  pass "External base install delegates all skills to all assistants"
else
  fail "External base install did not delegate all skills"
fi

export EXPECTED_NPX_ARGS='--yes skills add https://github.com/antfu/skills --skill vue --agent github-copilot --yes'
if ./install.sh --source external --skills vue --wrapper copilot --project-dir "$external_project" >/dev/null &&
   EXPECTED_NPX_ARGS='--yes skills add https://github.com/antfu/skills --skill vue --agent cursor --yes' ./install.sh --source external --skills vue --wrapper cursor --project-dir "$external_project" >/dev/null &&
  EXPECTED_NPX_ARGS='--yes skills add https://github.com/antfu/skills --skill vue --agent * --yes' ./install.sh --source external --skills vue --project-dir "$external_project" >/dev/null &&
  (cd "$external_project" && EXPECTED_NPX_ARGS='--yes skills add https://github.com/antfu/skills --skill vue --agent * --yes' "$ROOT_DIR/skills/vue/install.sh" >/dev/null) &&
  (cd "$external_project" && EXPECTED_NPX_ARGS='skills list' "$ROOT_DIR/list.sh" --source external --skills vue | grep -Fxq 'External skills from https://github.com/antfu/skills') &&
  (cd "$external_project" && EXPECTED_NPX_ARGS='skills remove https://github.com/antfu/skills --all' "$ROOT_DIR/uninstall.sh" --source external --skills vue >/dev/null); then
  pass "Vue installs selected skills for the requested assistants"
else
  fail "Vue skill selection or assistant targeting failed"
fi

EXPECTED_NPX_DIR="$(pwd -P)"
export EXPECTED_NPX_DIR
export EXPECTED_NPX_ARGS='--yes skills add https://github.com/samber/cc-skills-golang --skill golang-testing --agent github-copilot --yes'
if run_interactive_with_input "$ROOT_DIR/install.sh" $'1\n1\n2\n2\ngolang-testing\n'; then
  pass "Interactive external install selects one skill"
else
  fail "Interactive external install did not select one skill"
fi

combined_project="$tmp_root/combined-project"
mkdir -p "$combined_project"
export COMBINED_NPX_LOG="$tmp_root/combined-npx.log"
combined_output="$tmp_root/combined-output"
if ./install.sh --agents johnny-5-alive --skills docker golang ub-mode golang --wrapper copilot --project-dir "$combined_project" >"$combined_output" 2>&1 &&
   [[ -f "$combined_project/.github/agents/johnny-5-alive.agent.md" ]] &&
   [[ -f "$combined_project/.github/agents/code-reviewer.agent.md" ]] &&
   [[ -f "$combined_project/.github/agents/solutions-architect.agent.md" ]] &&
   [[ "$(wc -l < "$COMBINED_NPX_LOG" | tr -d ' ')" == 3 ]] &&
   grep -Fxq "$(cd "$combined_project" && pwd -P)|--yes skills add https://github.com/samber/cc-skills-golang --skill * --agent github-copilot --yes" "$COMBINED_NPX_LOG" &&
   grep -Fxq "$(cd "$combined_project" && pwd -P)|--yes skills add https://github.com/unclebob/ub-mode --skill * --agent github-copilot --yes" "$COMBINED_NPX_LOG" &&
   grep -Fxq "$(cd "$combined_project" && pwd -P)|--yes skills add https://github.com/docker/skills --skill docker-build-strategies --agent github-copilot --yes" "$COMBINED_NPX_LOG" &&
  grep -Fq 'Processed reference packages: docker golang ub-mode' "$combined_output"; then
  pass "Combined install targets the project and Copilot and reports placeholders"
else
  fail "Combined install failed to install agents and reference packages"
fi

: > "$COMBINED_NPX_LOG"
claude_reference_project="$tmp_root/claude-reference-project"
base_reference_project="$tmp_root/base-reference-project"
mkdir -p "$claude_reference_project" "$base_reference_project"
if (cd "$claude_reference_project" && "$ROOT_DIR/install.sh" --skills golang --skills ub-mode --wrapper claude >/dev/null) &&
  grep -Fxq "$(cd "$claude_reference_project" && pwd -P)|--yes skills add https://github.com/samber/cc-skills-golang --skill * --agent claude-code --yes" "$COMBINED_NPX_LOG" &&
  grep -Fxq "$(cd "$claude_reference_project" && pwd -P)|--yes skills add https://github.com/unclebob/ub-mode --skill * --agent claude-code --yes" "$COMBINED_NPX_LOG" &&
  "$ROOT_DIR/install.sh" --skills golang --wrapper none --project-dir "$base_reference_project" >/dev/null &&
  grep -Fxq "$(cd "$base_reference_project" && pwd -P)|--yes skills add https://github.com/samber/cc-skills-golang --all" "$COMBINED_NPX_LOG"; then
  pass "Standalone reference shorthand respects the project and selected wrapper"
else
  fail "Standalone reference shorthand or wrapper targeting failed"
fi

invalid_project="$tmp_root/combined-invalid-project"
mkdir -p "$invalid_project"
: > "$COMBINED_NPX_LOG"
if ! ./install.sh --skills >/dev/null 2>&1 &&
   ! ./install.sh --skills golang >/dev/null 2>&1 &&
  ! ./install.sh --agents code-reviewer >/dev/null 2>&1 &&
  ! ./install.sh --agents code-reviewer --agents --skills golang --wrapper copilot >/dev/null 2>&1 &&
  ! ./install.sh --skills golang --skills --wrapper copilot >/dev/null 2>&1 &&
   ! ./install.sh --agents johnny-5-alive --skills golang unknown --wrapper copilot --project-dir "$invalid_project" >/dev/null 2>&1 &&
   ! ./install.sh --skills golang --wrapper invalid >/dev/null 2>&1 &&
   ! ./install.sh --skills golang --wrapper copilot --project-dir "$tmp_root/missing" >/dev/null 2>&1 &&
   ! ./install.sh --skills golang --wrapper copilot >/dev/null 2>&1 &&
   ! ./install.sh --skills golang --wrapper copilot >/dev/null 2>&1 &&
   ! ./install.sh --package golang --wrapper copilot >/dev/null 2>&1 &&
   ! ./list.sh --source external --package golang >/dev/null 2>&1 &&
   ! ./uninstall.sh --source external --package golang >/dev/null 2>&1 &&
   ! ./install.sh --skills golang --wrapper copilot --source external >/dev/null 2>&1 &&
   ! ./install.sh --agents code-reviewer --skills golang --wrapper copilot >/dev/null 2>&1 &&
   [[ ! -e "$invalid_project/.github" && ! -s "$COMBINED_NPX_LOG" ]]; then
  pass "Combined install rejects invalid options before making changes"
else
  fail "Combined install option validation failed"
fi

defaults_project="$tmp_root/defaults-project"
mkdir -p "$defaults_project"
: > "$COMBINED_NPX_LOG"
if ./install.sh --wrapper copilot --project-dir "$defaults_project" >"$combined_output" 2>&1 &&
   [[ -f "$defaults_project/.github/agents/johnny-5-alive.agent.md" && -f "$defaults_project/.github/agents/product-manager.agent.md" ]] &&
  [[ "$(wc -l < "$COMBINED_NPX_LOG" | tr -d ' ')" == 4 ]] &&
   grep -Fq 'Processed reference packages: golang ub-mode python docker vue' "$combined_output"; then
  pass "Wrapper alone selects all agents and external packages"
else
  fail "Wrapper-only defaults failed"
fi

selected_agent_project="$tmp_root/selected-agent-project"
mkdir -p "$selected_agent_project"
: > "$COMBINED_NPX_LOG"
if ./install.sh --agents johnny-5-alive --wrapper copilot --project-dir "$selected_agent_project" >"$combined_output" 2>&1 &&
   [[ -f "$selected_agent_project/.github/agents/johnny-5-alive.agent.md" && -f "$selected_agent_project/.github/agents/product-manager.agent.md" ]] &&
  [[ "$(wc -l < "$COMBINED_NPX_LOG" | tr -d ' ')" == 4 ]] &&
   grep -Fq 'Processed reference packages: golang ub-mode python docker vue' "$combined_output"; then
  pass "Selected agent defaults to all external packages"
else
  fail "Selected agent did not default to all external packages"
fi

selected_skills_project="$tmp_root/selected-skills-project"
mkdir -p "$selected_skills_project"
: > "$COMBINED_NPX_LOG"
if ./install.sh --skills golang --wrapper copilot --project-dir "$selected_skills_project" >"$combined_output" 2>&1 &&
   [[ -f "$selected_skills_project/.github/agents/johnny-5-alive.agent.md" && -f "$selected_skills_project/.github/agents/product-manager.agent.md" ]] &&
   [[ "$(wc -l < "$COMBINED_NPX_LOG" | tr -d ' ')" == 1 ]] &&
   grep -Fxq 'Processed reference packages: golang' "$combined_output"; then
  pass "Selected packages default to all agents"
else
  fail "Selected packages did not default to all agents"
fi

empty_project="$tmp_root/empty-selections-project"
multiple_project="$tmp_root/multiple-agents-project"
mkdir -p "$empty_project" "$multiple_project"
: > "$COMBINED_NPX_LOG"
if ./install.sh --agents '' --skills --wrapper copilot --project-dir "$empty_project" >"$combined_output" 2>&1 &&
   [[ -f "$empty_project/.github/agents/product-manager.agent.md" ]] &&
   grep -Fq 'Processed reference packages: golang ub-mode python docker vue' "$combined_output" &&
   ./install.sh --agents code-reviewer product-manager --skills golang --wrapper copilot --project-dir "$multiple_project" >/dev/null &&
   [[ -f "$multiple_project/.github/agents/code-reviewer.agent.md" && -f "$multiple_project/.github/agents/product-manager.agent.md" && ! -e "$multiple_project/.github/agents/johnny-5-alive.agent.md" ]]; then
  pass "Empty selections default to all and multiple agents can be selected"
else
  fail "Empty or multiple selection handling failed"
fi

export FAIL_NPX_REPO='samber/cc-skills-golang'
if ! ./install.sh --skills golang ub-mode --wrapper copilot --project-dir "$combined_project" >"$combined_output" 2>&1 &&
   grep -Fq 'Failed reference packages: golang' "$combined_output" &&
  grep -Fq 'Processed reference packages: ub-mode' "$combined_output" &&
   grep -Fq 'https://github.com/unclebob/ub-mode' "$COMBINED_NPX_LOG"; then
  pass "Combined install reports failures and continues other packages"
else
  fail "Combined install did not report package failures correctly"
fi
unset FAIL_NPX_REPO

conflict_project="$tmp_root/combined-conflict-project"
mkdir -p "$conflict_project/.github/agents"
printf 'user agent\n' > "$conflict_project/.github/agents/johnny-5-alive.agent.md"
: > "$COMBINED_NPX_LOG"
if ! ./install.sh --agents johnny-5-alive --skills golang --wrapper copilot --project-dir "$conflict_project" >/dev/null 2>&1 &&
   grep -Fxq 'user agent' "$conflict_project/.github/agents/johnny-5-alive.agent.md" &&
   [[ ! -s "$COMBINED_NPX_LOG" ]]; then
  pass "Combined install checks agent conflicts before external installs"
else
  fail "Combined install did not preserve a conflicting agent"
fi

delegation_root="$tmp_root/delegation-workshop"
mkdir -p "$delegation_root/.github" "$delegation_root/.claude" "$delegation_root/.codex" "$delegation_root/.cursor"
cp "$ROOT_DIR/install.sh" "$delegation_root/"
cp -R "$ROOT_DIR/skills" "$delegation_root/"
cp -R "$ROOT_DIR/agents" "$delegation_root/"
cp -R "$ROOT_DIR/.github/agents" "$delegation_root/.github/"
cp -R "$ROOT_DIR/.claude/agents" "$delegation_root/.claude/"
cp -R "$ROOT_DIR/.codex/agents" "$delegation_root/.codex/"
cp -R "$ROOT_DIR/.cursor/agents" "$delegation_root/.cursor/"
printf '#!/usr/bin/env bash\nnpx fake-docker\n' > "$delegation_root/skills/docker/install.sh"
: > "$COMBINED_NPX_LOG"
if "$delegation_root/install.sh" --skills docker --wrapper copilot --project-dir "$combined_project" >/dev/null &&
   grep -Fxq "$(cd "$combined_project" && pwd -P)|fake-docker" "$COMBINED_NPX_LOG"; then
  pass "Combined install delegates Docker to its package installer"
else
  fail "Combined install did not delegate Docker to its package installer"
fi
export COMBINED_NPX_LOG="$tmp_root/combined-npx.log"
: > "$COMBINED_NPX_LOG"

if grep -Fxq 'name: "johnny-5-alive"' .claude/agents/johnny-5-alive.md &&
  grep -Fxq 'user-invocable: false' .claude/agents/johnny-5-alive.md &&
   grep -Fq '"Read", "Grep", "Glob", "Edit", "Write", "Bash", "Agent"' .claude/agents/johnny-5-alive.md &&
  grep -Fq 'Invoke required Claude agents by their IDs: software-developer, product-manager, code-reviewer, solutions-architect.' .claude/agents/johnny-5-alive.md &&
   grep -Fq 'return questions and approval requests to the parent agent' .claude/agents/johnny-5-alive.md &&
   grep -Fq '# Code Review' .claude/agents/code-reviewer.md; then
  pass "Claude artifacts contain native metadata and shared guidance"
else
  fail "Claude agent generation or guidance failed"
fi

copilot_project="$tmp_root/copilot-project"
mkdir -p "$copilot_project"
if ./install.sh --agents code-reviewer --project-dir "$copilot_project" >/dev/null &&
   ! ./install.sh --agents software-developer --wrapper claude --project-dir "$copilot_project" >/dev/null 2>&1 &&
  ./list.sh --source agents --project-dir "$copilot_project" | grep -Fqx 'code-reviewer: Copilot (.github/agents/code-reviewer.agent.md); Claude (not installed); Codex (not installed); Cursor (not installed)' &&
   ./list.sh --source agents --wrapper copilot --project-dir "$copilot_project" | grep -qx code-reviewer &&
   [[ -f "$copilot_project/.github/agents/code-reviewer.agent.md" && ! -e "$copilot_project/.claude/agents/software-developer.md" ]] &&
   ./uninstall.sh --source local --agents code-reviewer --project-dir "$copilot_project" >/dev/null &&
   [[ ! -e "$copilot_project/.github/agents/code-reviewer.agent.md" ]]; then
  pass "Copilot install rejects mixed Claude agents and lists its harness"
else
  fail "Copilot harness exclusivity or listing failed"
fi

claude_project="$tmp_root/claude-project"
mkdir -p "$claude_project"
if ./install.sh --agents code-reviewer --skills docker --wrapper claude --project-dir "$claude_project" >/dev/null &&
   ! ./install.sh --agents software-developer --project-dir "$claude_project" >/dev/null 2>&1 &&
  ./list.sh --source agents --project-dir "$claude_project" | grep -Fqx 'code-reviewer: Copilot (not installed); Claude (.claude/agents/code-reviewer.md); Codex (not installed); Cursor (not installed)' &&
   ./list.sh --source agents --wrapper claude --project-dir "$claude_project" | grep -qx code-reviewer &&
   [[ -f "$claude_project/.claude/agents/code-reviewer.md" && ! -e "$claude_project/.github/agents/software-developer.agent.md" ]] &&
   mkdir -p "$claude_project/.github/agents" &&
   cp .github/agents/code-reviewer.agent.md "$claude_project/.github/agents/code-reviewer.agent.md" &&
  ./list.sh --source agents --project-dir "$claude_project" | grep -Fqx 'code-reviewer: Copilot (.github/agents/code-reviewer.agent.md); Claude (.claude/agents/code-reviewer.md) [DUPLICATE: mixed VS Code formats]; Codex (not installed); Cursor (not installed)'; then
  pass "Claude install rejects mixed Copilot agents and lists duplicates"
else
  fail "Claude harness exclusivity or duplicate listing failed"
fi

claude_shared_project="$tmp_root/claude-shared-project"
mkdir -p "$claude_shared_project"
if ./install.sh --agents johnny-5-alive --skills docker --wrapper claude --project-dir "$claude_shared_project" >/dev/null &&
   ./install.sh --agents software-developer --skills docker --wrapper claude --project-dir "$claude_shared_project" >/dev/null &&
   ./uninstall.sh --source local --agents johnny-5-alive --wrapper claude --project-dir "$claude_shared_project" >/dev/null &&
   [[ ! -e "$claude_shared_project/.claude/agents/johnny-5-alive.md" && -f "$claude_shared_project/.claude/agents/code-reviewer.md" && -f "$claude_shared_project/.claude/agents/solutions-architect.md" ]] &&
   ./uninstall.sh --source local --agents software-developer --wrapper claude --project-dir "$claude_shared_project" >/dev/null &&
   [[ ! -e "$claude_shared_project/.claude/agents/code-reviewer.md" && ! -e "$claude_shared_project/.claude/agents/solutions-architect.md" ]]; then
  pass "Claude shared helpers remain until their last owner is removed"
else
  fail "Claude shared helper retention failed"
fi

claude_conflict_project="$tmp_root/claude-conflict-project"
mkdir -p "$claude_conflict_project/.claude/agents"
printf 'user agent\n' > "$claude_conflict_project/.claude/agents/code-reviewer.md"
if ! ./install.sh --agents johnny-5-alive --skills docker --wrapper claude --project-dir "$claude_conflict_project" >/dev/null 2>&1 &&
   grep -Fxq 'user agent' "$claude_conflict_project/.claude/agents/code-reviewer.md" &&
   [[ ! -e "$claude_conflict_project/.claude/agents/johnny-5-alive.md" ]]; then
  pass "Claude agent conflict preflight preserves user files"
else
  fail "Claude agent conflict preflight failed"
fi

claude_modified_project="$tmp_root/claude-modified-project"
mkdir -p "$claude_modified_project"
if ./install.sh --agents code-reviewer --skills docker --wrapper claude --project-dir "$claude_modified_project" >/dev/null &&
   printf '\nuser change\n' >> "$claude_modified_project/.claude/agents/code-reviewer.md" &&
   ./uninstall.sh --source local --agents code-reviewer --wrapper claude --project-dir "$claude_modified_project" >/dev/null 2>&1 &&
   grep -Fxq 'user change' "$claude_modified_project/.claude/agents/code-reviewer.md"; then
  pass "Claude uninstall preserves modified agent files"
else
  fail "Claude uninstall did not preserve a modified agent"
fi

codex_skill_project="$tmp_root/codex-skill-project"
mkdir -p "$codex_skill_project"
if ./install.sh --source local --skills code-review --wrapper codex --project-dir "$codex_skill_project" >/dev/null &&
   grep -Fxq 'name: "code-review"' "$codex_skill_project/.agents/skills/code-review/SKILL.md" &&
  codex_skill_listing="$(./list.sh --source local --wrapper codex --project-dir "$codex_skill_project")" &&
  grep -qx code-review <<<"$codex_skill_listing" &&
   ./uninstall.sh --source local --skills code-review --wrapper codex --project-dir "$codex_skill_project" >/dev/null &&
   [[ ! -e "$codex_skill_project/.agents/skills/code-review" ]]; then
  pass "Codex project skill install/list/uninstall lifecycle"
else
  fail "Codex project skill lifecycle failed"
fi

codex_user_home="$tmp_root/codex-user-home"
mkdir -p "$codex_user_home"
if HOME="$codex_user_home" ./install.sh --source local --skills code-review --wrapper codex >/dev/null &&
   HOME="$codex_user_home" ./list.sh --source local --wrapper codex | grep -qx code-review &&
  mkdir -p "$codex_user_home/.agents/skills/code-review/user-empty-dir" &&
   printf '\nuser edit\n' >> "$codex_user_home/.agents/skills/code-review/SKILL.md" &&
   ! HOME="$codex_user_home" ./uninstall.sh --source local --skills code-review --wrapper codex >/dev/null 2>&1 &&
  grep -Fq 'user edit' "$codex_user_home/.agents/skills/code-review/SKILL.md" &&
  [[ -d "$codex_user_home/.agents/skills/code-review/user-empty-dir" ]]; then
  pass "Codex user skill uninstall preserves modified files"
else
  fail "Codex user skill lifecycle or modified-file preservation failed"
fi

codex_agent_project="$tmp_root/codex-agent-project"
mkdir -p "$codex_agent_project"
codex_conflict_project="$tmp_root/codex-conflict-project"
mkdir -p "$codex_conflict_project/.codex/agents"
cp .codex/agents/code-reviewer.toml "$codex_conflict_project/.codex/agents/code-reviewer.toml"
if ! ./install.sh --agents code-reviewer --wrapper codex --project-dir "$codex_conflict_project" >/dev/null 2>&1 &&
  [[ ! -e "$codex_conflict_project/.ai-workshop/installed-agents/codex/code-reviewer.agent" ]] &&
  ./install.sh --agents code-reviewer --project-dir "$codex_agent_project" >/dev/null &&
   ! ./install.sh --agents code-reviewer --skills docker --wrapper codex >/dev/null 2>&1 &&
   ./install.sh --agents software-developer --wrapper codex --project-dir "$codex_agent_project" >/dev/null &&
   [[ -f "$codex_agent_project/.github/agents/code-reviewer.agent.md" ]] &&
   [[ -f "$codex_agent_project/.codex/agents/software-developer.toml" ]] &&
   [[ -f "$codex_agent_project/.codex/agents/solutions-architect.toml" ]] &&
   ./list.sh --source agents --wrapper codex --project-dir "$codex_agent_project" | grep -q 'software-developer (' &&
   ./list.sh --source agents --project-dir "$codex_agent_project" | grep -Fq 'Codex (.codex/agents/software-developer.toml)' &&
   ./uninstall.sh --source local --agents software-developer --wrapper codex --project-dir "$codex_agent_project" >/dev/null &&
   [[ ! -e "$codex_agent_project/.codex/agents/software-developer.toml" && -f "$codex_agent_project/.github/agents/code-reviewer.agent.md" ]]; then
  pass "Codex project agents preserve Copilot coexistence and combined-install scope"
else
  fail "Codex project agent lifecycle or combined-install behavior failed"
fi

codex_combined_project="$tmp_root/codex-combined-project"
mkdir -p "$codex_combined_project"
if ./install.sh --agents code-reviewer --skills docker --wrapper codex --project-dir "$codex_combined_project" > "$tmp_root/codex-combined-output" 2>&1 &&
   [[ -f "$codex_combined_project/.codex/agents/code-reviewer.toml" ]] &&
   grep -Fq 'Processed reference packages: docker' "$tmp_root/codex-combined-output" &&
   ./uninstall.sh --source local --agents code-reviewer --wrapper codex --project-dir "$codex_combined_project" >/dev/null &&
   [[ ! -e "$codex_combined_project/.codex/agents/code-reviewer.toml" ]]; then
  pass "Codex combined agent and external package install"
else
  fail "Codex combined install did not target the selected project"
fi

codex_agent_home="$tmp_root/codex-agent-home"
mkdir -p "$codex_agent_home"
if CODEX_HOME="$codex_agent_home" ./install.sh --agents code-reviewer --wrapper codex >/dev/null &&
   CODEX_HOME="$codex_agent_home" ./list.sh --source agents --wrapper codex | grep -Fq "code-reviewer ($codex_agent_home/agents/code-reviewer.toml)" &&
   printf '\nuser edit\n' >> "$codex_agent_home/agents/code-reviewer.toml" &&
  CODEX_HOME="$codex_agent_home" ./uninstall.sh --source local --agents code-reviewer --wrapper codex >/dev/null 2>&1 &&
   grep -Fq 'user edit' "$codex_agent_home/agents/code-reviewer.toml"; then
  pass "Codex user agent uninstall preserves modified files"
else
  fail "Codex user agent lifecycle or modified-file preservation failed"
fi

cursor_skill_project="$tmp_root/cursor-skill-project"
mkdir -p "$cursor_skill_project"
if ./install.sh --skills code-review --wrapper cursor --project-dir "$cursor_skill_project" >/dev/null &&
   grep -Fxq 'name: "code-review"' "$cursor_skill_project/.cursor/skills/code-review/SKILL.md" &&
  cursor_skill_listing="$(./list.sh --source local --wrapper cursor --project-dir "$cursor_skill_project")" &&
  grep -qx code-review <<<"$cursor_skill_listing" &&
   ./uninstall.sh --source local --skills code-review --wrapper cursor --project-dir "$cursor_skill_project" >/dev/null &&
   [[ ! -e "$cursor_skill_project/.cursor/skills/code-review" ]]; then
  pass "Cursor project skill install/list/uninstall lifecycle"
else
  fail "Cursor project skill lifecycle failed"
fi

cursor_skill_home="$tmp_root/cursor-skill-home"
mkdir -p "$cursor_skill_home"
if HOME="$cursor_skill_home" ./install.sh --skills code-review --wrapper cursor >/dev/null &&
  cursor_user_skill_listing="$(HOME="$cursor_skill_home" ./list.sh --source local --wrapper cursor)" &&
  grep -qx code-review <<<"$cursor_user_skill_listing" &&
   mkdir -p "$cursor_skill_home/.cursor/skills/code-review/user-empty-dir" &&
   printf '\nuser edit\n' >> "$cursor_skill_home/.cursor/skills/code-review/SKILL.md" &&
   ! HOME="$cursor_skill_home" ./uninstall.sh --source local --skills code-review --wrapper cursor >/dev/null 2>&1 &&
   grep -Fq 'user edit' "$cursor_skill_home/.cursor/skills/code-review/SKILL.md" &&
   [[ -d "$cursor_skill_home/.cursor/skills/code-review/user-empty-dir" ]]; then
  pass "Cursor user skill uninstall preserves modified content and directories"
else
  fail "Cursor user skill lifecycle or preservation failed"
fi

cursor_agent_project="$tmp_root/cursor-agent-project"
mkdir -p "$cursor_agent_project"
cursor_agent_project_path="$(cd "$cursor_agent_project" && pwd -P)"
if ./install.sh --agents code-reviewer --project-dir "$cursor_agent_project" >/dev/null &&
   ./install.sh --agents code-reviewer --wrapper cursor --project-dir "$cursor_agent_project" >/dev/null &&
   [[ -f "$cursor_agent_project/.github/agents/code-reviewer.agent.md" && -f "$cursor_agent_project/.cursor/agents/code-reviewer.md" ]] &&
  cursor_project_agent_listing="$(./list.sh --source agents --wrapper cursor --project-dir "$cursor_agent_project")" &&
  grep -Fq "code-reviewer ($cursor_agent_project_path/.cursor/agents/code-reviewer.md)" <<<"$cursor_project_agent_listing" &&
   cursor_agent_listing="$(./list.sh --source agents --project-dir "$cursor_agent_project")" &&
   grep -Fq 'Cursor (.cursor/agents/code-reviewer.md)' <<<"$cursor_agent_listing" &&
   ! grep -Fq 'DUPLICATE' <<<"$cursor_agent_listing" &&
   ./uninstall.sh --source local --agents code-reviewer --wrapper cursor --project-dir "$cursor_agent_project" >/dev/null &&
   [[ -f "$cursor_agent_project/.github/agents/code-reviewer.agent.md" && ! -e "$cursor_agent_project/.cursor/agents/code-reviewer.md" ]]; then
  pass "Cursor project agents coexist with Copilot and list their native path"
else
  fail "Cursor project agent lifecycle or Copilot coexistence failed"
fi

cursor_combined_project="$tmp_root/cursor-combined-project"
mkdir -p "$cursor_combined_project"
if ! ./install.sh --agents code-reviewer --skills docker --wrapper cursor >/dev/null 2>&1 &&
   ./install.sh --agents code-reviewer --skills docker --wrapper cursor --project-dir "$cursor_combined_project" > "$tmp_root/cursor-combined-output" 2>&1 &&
   [[ -f "$cursor_combined_project/.cursor/agents/code-reviewer.md" ]] &&
   grep -Fq 'Processed reference packages: docker' "$tmp_root/cursor-combined-output" &&
   ./uninstall.sh --source local --agents code-reviewer --wrapper cursor --project-dir "$cursor_combined_project" >/dev/null &&
   [[ ! -e "$cursor_combined_project/.cursor/agents/code-reviewer.md" ]]; then
  pass "Cursor combined agent install requires explicit project scope"
else
  fail "Cursor combined install scope behavior failed"
fi

cursor_agent_home="$tmp_root/cursor-agent-home"
mkdir -p "$cursor_agent_home"
if HOME="$cursor_agent_home" ./install.sh --agents code-reviewer --wrapper cursor >/dev/null &&
  cursor_user_agent_listing="$(HOME="$cursor_agent_home" ./list.sh --source agents --wrapper cursor)" &&
  grep -Fq "code-reviewer ($cursor_agent_home/.cursor/agents/code-reviewer.md)" <<<"$cursor_user_agent_listing" &&
   printf '\nuser edit\n' >> "$cursor_agent_home/.cursor/agents/code-reviewer.md" &&
   HOME="$cursor_agent_home" ./uninstall.sh --source local --agents code-reviewer --wrapper cursor >/dev/null 2>&1 &&
   grep -Fq 'user edit' "$cursor_agent_home/.cursor/agents/code-reviewer.md"; then
  pass "Cursor user agent uninstall preserves modified files"
else
  fail "Cursor user agent lifecycle or modified-file preservation failed"
fi

interactive_all_project="$tmp_root/interactive-all-project"
mkdir -p "$interactive_all_project"
all_agents_choice="$(($(python3 "$ROOT_DIR/agents/manifest.py" list | wc -l) + 1))"
if (cd "$interactive_all_project" && run_interactive_with_input "$ROOT_DIR/install.sh" $'2\n2\n1\n'"$all_agents_choice"$'\n') &&
   [[ -f "$interactive_all_project/.github/agents/software-developer.agent.md" ]] &&
   [[ -f "$interactive_all_project/.github/agents/code-reviewer.agent.md" ]] &&
  [[ -f "$interactive_all_project/.github/agents/code-reviewer.agent.md" ]]; then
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
