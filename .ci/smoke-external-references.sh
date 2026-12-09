#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

report_dir="${CI_REPORTS_DIR:-reports}"
mkdir -p "$report_dir"
junit_file="$report_dir/junit-smoke-external.xml"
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
<testsuite name="external-reference-smoke" tests="1" failures="0">
  <testcase classname="ci.external" name="external reference checks"/>
</testsuite>
EOF
  else
    local failure_xml=""
    local message escaped_message
    for message in "${failure_messages[@]}"; do
      escaped_message="$(xml_escape "$message")"
      failure_xml+="  <testcase classname=\"ci.external\" name=\"${escaped_message}\"><failure message=\"${escaped_message}\"/></testcase>"
      failure_xml+=$'\n'
    done
    cat >"$junit_file" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<testsuite name="external-reference-smoke" tests="${#failure_messages[@]}" failures="${failures}">
${failure_xml}</testsuite>
EOF
  fi
  echo "JUnit report written to: $junit_file"
}

if [[ "${RUN_EXTERNAL_SKILL_CHECKS:-false}" != "true" ]]; then
  pass "External checks skipped; RUN_EXTERNAL_SKILL_CHECKS is not true"
  write_report
  exit 0
fi

if ! command -v npx >/dev/null 2>&1; then
  fail "npx is required for external reference checks"
else
  pass "npx is available"

  echo "Checking external package argument handling without modifying installs"
  if ./install.sh --source external --package golang --wrapper none --all --help >/dev/null 2>&1; then
    pass "Go package accepted the headless --help path"
  else
    fail "Go package failed the headless --help path"
  fi
fi

active_upstream_packages=(golang ub-mode)

for package_dir in skills/*; do
  [[ -d "$package_dir" && ( -f "$package_dir/install.sh" || -d "$package_dir/wrappers" ) ]] || continue
  package_name="${package_dir##*/}"
  install_script="$package_dir/install.sh"

  if [[ ! -f "$install_script" ]]; then
    fail "Missing install script: $install_script"
    continue
  fi

  if bash -n "$install_script"; then
    pass "Install script syntax valid: $install_script"
  else
    fail "Install script syntax invalid: $install_script"
  fi

  is_active_upstream=false
  for active_package in "${active_upstream_packages[@]}"; do
    if [[ "$package_name" == "$active_package" ]]; then
      is_active_upstream=true
      break
    fi
  done

  if [[ "$is_active_upstream" == false ]] && grep -Eq 'npx skills add|github\.com' "$install_script"; then
    fail "Reference package is not registered as active but has upstream content: $install_script"
  else
    pass "Reference package status is consistent: $package_name"
  fi
done

write_report

if [[ "$failures" -ne 0 ]]; then
  exit 1
fi

echo "Optional external reference checks complete."
