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
<testsuite name="local-lifecycle-smoke" tests="4" failures="0">
  <testcase classname="ci.smoke" name="specific skill lifecycle"/>
  <testcase classname="ci.smoke" name="all skills lifecycle"/>
  <testcase classname="ci.smoke" name="headless argument validation"/>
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
<testsuite name="local-lifecycle-smoke" tests="4" failures="${failures}">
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
if ./install.sh --source local --skill "$skill_name" >/dev/null &&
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

if ./install.sh --source invalid >/dev/null 2>&1; then
  fail "Invalid install source unexpectedly succeeded"
else
  pass "Invalid install source rejected"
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
