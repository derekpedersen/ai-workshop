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

manifest_validator="agents/manifest.py"
if [[ ! -f "$manifest_validator" ]]; then
  fail "Missing agent manifest validator: $manifest_validator"
elif ! command -v python3 >/dev/null 2>&1; then
  fail "Python 3 is required to validate agents/manifest.json"
elif ! python3 "$manifest_validator" validate; then
  fail "Agent JSON manifest validation failed"
else
  pass "Agent JSON manifest, adapters, packages, skills, aliases, and dependencies are valid"
fi

for automation in .ci/*.sh; do
  [[ -f "$automation" ]] || continue
  if [[ ! -x "$automation" ]]; then
    fail "CI automation script is not executable: $automation"
  else
    pass "CI automation script executable: $automation"
  fi
done

if grep -Fq 'shellcheck' .ci/bootstrap-ci-tools.sh && grep -Fq 'python3' .ci/bootstrap-ci-tools.sh; then
  pass "CI tool bootstrap provisions ShellCheck and Python 3"
else
  fail "CI tool bootstrap does not provision both ShellCheck and Python 3"
fi

package_dirs=()
while IFS= read -r package_dir; do
  [[ -f "$package_dir/install.sh" || -d "$package_dir/wrappers" ]] && package_dirs+=("$package_dir")
done < <(find skills -mindepth 1 -maxdepth 1 -type d | sort)

if [[ ${#package_dirs[@]} -eq 0 ]]; then
  fail "No external packages found under skills/"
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
  package_dir="skills/$package"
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
