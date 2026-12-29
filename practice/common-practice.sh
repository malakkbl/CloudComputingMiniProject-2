#!/usr/bin/env bash
# Helpers for the practice scripts. Reuses the project's common.sh
# (platform detection, run, ok, fail, require...).
# shellcheck source=../scripts/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../scripts/common.sh"

# shellcheck disable=SC2034  # used by the scripts that source this file
PRACTICE_DIR="$ROOT_DIR/practice"

# Pause between steps so each output can be screenshotted.
# Disable with:  PAUSE=0 bash practice/part1.sh
step() {
  banner "$*"
}
pause() {
  if [ "${PAUSE:-1}" != "0" ] && [ -t 0 ]; then
    printf '\n[Enter] next step... '
    read -r _
  fi
}

# True if a Kubernetes object exists, e.g.  exists deployment m351-deployment
exists() { kubectl get "$1" "$2" >/dev/null 2>&1; }
