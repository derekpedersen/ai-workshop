#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if command -v shellcheck >/dev/null 2>&1; then
  if shellcheck --version >/dev/null 2>&1; then
    shellcheck_version="$(shellcheck --version | grep '^version:' | head -n 1)"
    echo "shellcheck already available: $shellcheck_version"
    exit 0
  fi

  echo "shellcheck is on PATH but cannot execute successfully." >&2
fi

echo "shellcheck was not found on PATH. Attempting bootstrap install."

install_with_apk() {
  apk add --no-cache shellcheck
}

install_with_apt() {
  apt-get update
  DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends shellcheck
}

install_with_dnf() {
  dnf install -y shellcheck
}

install_with_yum() {
  yum install -y shellcheck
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
  echo "No supported package manager found for shellcheck bootstrap." >&2
  exit 1
fi

if command -v shellcheck >/dev/null 2>&1; then
  if shellcheck --version >/dev/null 2>&1; then
    shellcheck_version="$(shellcheck --version | grep '^version:' | head -n 1)"
    echo "shellcheck bootstrap install complete: $shellcheck_version"
    exit 0
  fi

  echo "shellcheck is on PATH but cannot execute successfully." >&2
fi

echo "shellcheck install command completed but shellcheck is still unavailable on PATH." >&2
exit 1
