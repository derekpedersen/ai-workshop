#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

shellcheck_available=false
python_available=false

if command -v shellcheck >/dev/null 2>&1 && shellcheck --version >/dev/null 2>&1; then
  shellcheck_available=true
fi
if command -v python3 >/dev/null 2>&1 && python3 --version >/dev/null 2>&1; then
  python_available=true
fi

if [[ "$shellcheck_available" == true && "$python_available" == true ]]; then
  shellcheck_version="$(shellcheck --version | grep '^version:' | head -n 1)"
  python_version="$(python3 --version 2>&1)"
  echo "ci tools already available: $shellcheck_version; $python_version"
  exit 0
fi

echo "Required CI tools missing. Attempting bootstrap install."

install_with_apk() {
  apk add --no-cache shellcheck python3
}

install_with_apt() {
  apt-get update
  DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends shellcheck python3
}

install_with_dnf() {
  dnf install -y shellcheck python3
}

install_with_yum() {
  yum install -y shellcheck python3
}

if command -v apk >/dev/null 2>&1; then
  install_with_apk
elif command -v apt-get >/dev/null 2>&1; then
  install_with_apt
elif command -v dnf >/dev/null 2>&1; then
  install_with_dnf
elif command -v yum >/dev/null 2>&1; then
  install_with_yum
else
  echo "No supported package manager found for CI tool bootstrap." >&2
  exit 1
fi

if command -v shellcheck >/dev/null 2>&1 && shellcheck --version >/dev/null 2>&1; then
  shellcheck_available=true
else
  echo "ShellCheck is unavailable after the bootstrap install." >&2
fi
if command -v python3 >/dev/null 2>&1 && python3 --version >/dev/null 2>&1; then
  python_available=true
else
  echo "Python 3 is unavailable after the bootstrap install." >&2
fi

if [[ "$shellcheck_available" != true || "$python_available" != true ]]; then
  exit 1
fi

shellcheck_version="$(shellcheck --version | grep '^version:' | head -n 1)"
python_version="$(python3 --version 2>&1)"
echo "CI tool bootstrap install complete: $shellcheck_version; $python_version"
