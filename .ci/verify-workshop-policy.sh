#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

report_dir="${CI_REPORTS_DIR:-reports}"
mkdir -p "$report_dir"
junit_file="$report_dir/junit-workshop-policy.xml"
failures=0
failure_messages=()

test_start() {
  :
}

fail() {
  failures=$((failures + 1))
  failure_messages+=("$1")
  echo "FAIL: $1" >&2
}

pass() {
  echo "PASS: $1"
}

xml_escape() {
  local value="$1"
  value="${value//&/&amp;}"
  value="${value//</&lt;}"
  value="${value//>/&gt;}"
  value="${value//\"/&quot;}"
  printf '%s' "$value"
}

required_root_scripts=(install.sh uninstall.sh list.sh)
for script in "${required_root_scripts[@]}"; do
  if [[ ! -f "$script" ]]; then
    fail "Missing required root lifecycle script: $script"
  elif [[ ! -x "$script" ]]; then
    fail "Root lifecycle script is not executable: $script"
  else
    pass "Root lifecycle script present and executable: $script"
  fi
done

reviewer_agent=".github/agents/local-code-review.agent.md"
if [[ ! -f "$reviewer_agent" ]]; then
  fail "Missing Copilot workspace reviewer agent: $reviewer_agent"
elif ! grep -q '^name: Local Code Reviewer$' "$reviewer_agent" ||
     ! grep -q 'tools: \[read, search, execute\]' "$reviewer_agent" ||
     ! grep -q 'skills/code-review/README.md' "$reviewer_agent" ||
     ! grep -q 'This report is the only file you may create or edit' "$reviewer_agent" ||
     ! grep -q '.ai-workshop/reviews/review_<short-head-sha>.md' "$reviewer_agent"; then
  fail "Copilot reviewer agent is missing required identity, tools, review guidance, or report boundary: $reviewer_agent"
else
  pass "Copilot reviewer agent, review guidance, and report boundary are present"
fi

validator_agent=".github/agents/local-test-validator.agent.md"
if [[ ! -f "$validator_agent" ]]; then
  fail "Missing Copilot test validator agent: $validator_agent"
elif ! grep -q '^name: Local Test Validator$' "$validator_agent" ||
     ! grep -q 'tools: \[read, search, execute\]' "$validator_agent" ||
     ! grep -q 'skills/testing/README.md' "$validator_agent" ||
     ! grep -q 'NOT CONFIGURED' "$validator_agent" ||
     ! grep -q '.ai-workshop/validation/validation_<short-head-sha>.md' "$validator_agent"; then
  fail "Copilot test validator is missing required identity, tools, testing guidance, coverage status, or report boundary: $validator_agent"
else
  pass "Copilot test validator, testing guidance, and validation report contract are present"
fi

agents_manifest="agents/manifest.tsv"
if [[ ! -f "$agents_manifest" ]]; then
  fail "Missing agent manifest: $agents_manifest"
else
  manifest_agent_ids=()
  while IFS=$'\t' read -r agent_id harness agent_file required_skills || [[ -n "$agent_id" ]]; do
    [[ -z "$agent_id" || "$agent_id" == \#* ]] && continue

    if [[ " ${manifest_agent_ids[*]} " == *" $agent_id "* ]]; then
      fail "Duplicate agent id in manifest: $agent_id"
      continue
    fi
    manifest_agent_ids+=("$agent_id")

    if [[ "$harness" != "vscode-copilot" ]]; then
      fail "Unsupported agent harness in manifest for $agent_id: $harness"
    fi
    if [[ "$agent_file" != ".github/agents/$agent_id.agent.md" || ! -f "$agent_file" ]]; then
      fail "Manifest agent file is missing or does not match id $agent_id: $agent_file"
    fi

    if [[ "$required_skills" != "-" ]]; then
      IFS=',' read -r -a manifest_skills <<< "$required_skills"
      for manifest_skill in "${manifest_skills[@]}"; do
        if [[ ! -d "skills/$manifest_skill" ]]; then
          fail "Manifest skill is missing for $agent_id: $manifest_skill"
        fi
      done
    fi
  done < "$agents_manifest"

  if [[ ${#manifest_agent_ids[@]} -eq 0 ]]; then
    fail "Agent manifest contains no agent entries: $agents_manifest"
  else
    pass "Agent manifest entries reference supported runtimes, agent files, and skills"
  fi

  while IFS= read -r agent_file; do
    agent_id="${agent_file##*/}"
    agent_id="${agent_id%.agent.md}"
    if [[ " ${manifest_agent_ids[*]} " != *" $agent_id "* ]]; then
      fail "Copilot agent file is not registered in $agents_manifest: $agent_file"
    fi
  done < <(find .github/agents -mindepth 1 -maxdepth 1 -type f -name '*.agent.md' | sort)
fi

for automation in .ci/*.sh; do
  [[ -f "$automation" ]] || continue
  if [[ ! -x "$automation" ]]; then
    fail "CI automation script is not executable: $automation"
  else
    pass "CI automation script executable: $automation"
  fi
done

package_dirs=()
while IFS= read -r package_dir; do
  package_dirs+=("$package_dir")
done < <(find references -mindepth 1 -maxdepth 1 -type d | sort)

if [[ ${#package_dirs[@]} -eq 0 ]]; then
  fail "No reference packages found under references/"
fi

for package_dir in "${package_dirs[@]}"; do
  install_script="$package_dir/install.sh"
  wrappers_dir="$package_dir/wrappers"

  if [[ ! -f "$install_script" ]]; then
    fail "Missing install script: $install_script"
  elif [[ ! -x "$install_script" ]]; then
    fail "Install script is not executable: $install_script"
  else
    pass "Install script present and executable: $install_script"
  fi

  if [[ ! -d "$wrappers_dir" ]]; then
    fail "Missing wrappers directory: $wrappers_dir"
    continue
  fi

  wrappers=()
  while IFS= read -r wrapper; do
    wrappers+=("$wrapper")
  done < <(find "$wrappers_dir" -mindepth 1 -maxdepth 1 -type f -name '*.sh' | sort)

  if [[ ${#wrappers[@]} -eq 0 ]]; then
    fail "No wrapper scripts found in: $wrappers_dir"
  fi

  for wrapper in "${wrappers[@]}"; do
    if [[ ! -x "$wrapper" ]]; then
      fail "Wrapper script is not executable: $wrapper"
    elif ! grep -q '"$TOOL_DIR/install.sh" "$@"' "$wrapper"; then
      fail "Wrapper does not delegate to package install.sh: $wrapper"
    else
      pass "Wrapper delegates to package install.sh: $wrapper"
    fi
  done

done

placeholder_packages=(python docker vue)
for package in "${placeholder_packages[@]}"; do
  package_dir="references/$package"
  install_script="$package_dir/install.sh"
  readme="$package_dir/README.md"

  if [[ -f "$install_script" ]] && grep -Eq 'github\.com|REPO_URL|npx skills add' "$install_script"; then
    fail "Placeholder package contains upstream install content: $install_script"
  else
    pass "Placeholder package is not configured with upstream install content: $package"
  fi

  if [[ -f "$readme" ]] && ! grep -qi 'placeholder\|no upstream' "$readme"; then
    fail "Placeholder package README is missing placeholder status: $readme"
  else
    pass "Placeholder package documentation is explicit: $package"
  fi
done

if [[ "$failures" -eq 0 ]]; then
  cat >"$junit_file" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<testsuite name="workshop-policy" tests="1" failures="0">
  <testcase classname="ci.policy" name="all workshop policy checks"/>
</testsuite>
EOF
else
  failure_xml=""
  for message in "${failure_messages[@]}"; do
    escaped_message="$(xml_escape "$message")"
    failure_xml+="  <testcase classname=\"ci.policy\" name=\"${escaped_message}\"><failure message=\"${escaped_message}\"/></testcase>"
    failure_xml+=$'\n'
  done
  cat >"$junit_file" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<testsuite name="workshop-policy" tests="${#failure_messages[@]}" failures="${failures}">
${failure_xml}</testsuite>
EOF
fi

echo "JUnit report written to: $junit_file"

if [[ "$failures" -ne 0 ]]; then
  exit 1
fi

echo "Workshop policy checks complete."
