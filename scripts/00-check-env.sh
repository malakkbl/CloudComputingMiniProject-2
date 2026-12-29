#!/usr/bin/env bash
# Run this first, on every teammate's machine (macOS Terminal or Ubuntu on WSL2).
# It checks the tools and catches the usual Windows/WSL pitfalls before Task 1.
source "$(dirname "$0")/common.sh"

problems=0
warn() { printf '%s! %s%s\n' "$RED" "$*" "$RESET"; problems=$((problems + 1)); }

banner "Environment check"
echo "Platform : $PLATFORM ($(uname -sm))"
echo "Bash     : $BASH_VERSION"
echo "Project  : $ROOT_DIR"

# 1. Tools
for cmd in docker minikube kubectl curl; do
  if path="$(command -v "$cmd")"; then
    ok "$cmd found at $path"
  else
    warn "$cmd is missing: $(install_hint "$cmd")"
  fi
done

# 2. Docker daemon (Docker Desktop on macOS and Windows)
if command -v docker >/dev/null 2>&1; then
  if docker info >/dev/null 2>&1; then
    ok "Docker is running ($(docker version --format '{{.Server.Version}}' 2>/dev/null || echo '?'))"
  else
    warn "Docker is not reachable: $(docker_hint)"
  fi
fi

# 3. Versions (handy for the report)
command -v minikube >/dev/null 2>&1 && echo "minikube : $(minikube version --short 2>/dev/null || echo '?')"
command -v kubectl  >/dev/null 2>&1 && echo "kubectl  : $(kubectl version --client 2>/dev/null | head -n 1)"

# 4. Windows line endings: a CRLF script fails with "$'\r': command not found".
crlf_files="$(grep -rlI $'\r' "$ROOT_DIR/scripts" "$ROOT_DIR/k8s" "$ROOT_DIR/app" "$ROOT_DIR/Makefile" 2>/dev/null || true)"
if [ -n "$crlf_files" ]; then
  warn "Windows (CRLF) line endings in:"
  printf '%s\n' "$crlf_files" | sed 's/^/    /'
  echo "    fix: sudo apt install -y dos2unix && dos2unix scripts/*.sh k8s/*.yaml app/* Makefile"
else
  ok "Line endings are Unix (LF)"
fi

# 5. WSL-specific checks
if [ "$PLATFORM" = "wsl" ]; then
  case "$ROOT_DIR" in
    /mnt/*) warn "Project is on the Windows drive ($ROOT_DIR). Copy it into the Linux home (cp -r ... ~/) : it is much faster and avoids permission problems." ;;
    *)      ok "Project is inside the WSL filesystem" ;;
  esac
  for cmd in minikube kubectl; do
    p="$(command -v "$cmd" 2>/dev/null || true)"
    case "$p" in
      /mnt/*|*.exe) warn "$cmd resolves to a Windows binary ($p). Install the Linux one inside WSL (README)." ;;
    esac
  done
fi

echo
if [ "$problems" -eq 0 ]; then
  ok "All good. Next: bash scripts/01-start-cluster.sh"
else
  fail "$problems problem(s) to fix before Task 1"
fi
