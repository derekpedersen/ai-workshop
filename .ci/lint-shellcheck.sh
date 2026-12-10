#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

report_dir="${CI_REPORTS_DIR:-reports}"
mkdir -p "$report_dir"
report_file="$report_dir/shellcheck-checkstyle.xml"

required="${SHELLCHECK_REQUIRED:-true}"
required="$(printf '%s' "$required" | tr '[:upper:]' '[:lower:]')"

if ! command -v shellcheck >/dev/null 2>&1; then
  if [[ "$required" == "true" ]]; then
    echo "shellcheck is required but was not found on PATH." >&2
    echo "Install shellcheck on the Jenkins agent, then rerun." >&2
    exit 1
  fi

  echo "shellcheck is not available; skipping lint in optional mode." >&2
  exit 0
fi

shell_scripts=()
while IFS= read -r script; do
  shell_scripts+=("$script")
done < <(find . -type f -name "*.sh" -not -path "./.git/*" | sort)

if [[ ${#shell_scripts[@]} -eq 0 ]]; then
  echo "No shell scripts found."
  exit 0
fi

echo "Running shellcheck on ${#shell_scripts[@]} shell scripts"
set +e
shellcheck --severity=warning --format=checkstyle "${shell_scripts[@]}" >"$report_file"
shellcheck_status=$?
set -e

if [[ "$shellcheck_status" -ne 0 ]]; then
  shellcheck --severity=warning "${shell_scripts[@]}" >&2 || true
  if [[ "$required" == "true" ]]; then
    echo "shellcheck reported issues (exit code: $shellcheck_status)." >&2
    exit "$shellcheck_status"
  fi

  echo "shellcheck reported issues (exit code: $shellcheck_status) but optional mode is enabled; continuing." >&2
fi

echo "Shellcheck report written to: $report_file"

echo "Shellcheck validation complete."
