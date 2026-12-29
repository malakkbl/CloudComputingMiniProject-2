#!/usr/bin/env bash
# shellcheck disable=SC2034  # settings below are used by the scripts that source this file
# Shared settings and helpers, sourced by every numbered script.
# One set of scripts for the whole team:
#   macOS   -> Terminal (bash 3.2 or newer)
#   Windows -> Ubuntu on WSL2 (NOT Git Bash, NOT PowerShell)
#   Linux   -> any bash

set -euo pipefail

# ---- platform detection ----------------------------------------------------
case "$(uname -s)" in
  Darwin) PLATFORM="macos" ;;
  Linux)
    if grep -qi microsoft /proc/version 2>/dev/null; then PLATFORM="wsl"; else PLATFORM="linux"; fi ;;
  MINGW*|MSYS*|CYGWIN*)
    printf 'These scripts must run in Ubuntu on WSL2, not in Git Bash/Cygwin.\n' >&2
    printf 'Open the "Ubuntu" app (or run "wsl" in PowerShell) and retry. See README, Windows setup.\n' >&2
    exit 1 ;;
  *) PLATFORM="unknown" ;;
esac

# ---- project settings (change here only) -----------------------------------
APP_NAME="m351-web"                 # Deployment name and pod label app=...
SERVICE_NAME="m351-web-svc"         # Service name
IMAGE="m351-web:1.0"                # local image built inside Minikube
REPLICAS=3

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$ROOT_DIR/app"
K8S_DIR="$ROOT_DIR/k8s"

# ---- output helpers ---------------------------------------------------------
if [ -t 1 ]; then
  BOLD=$'\033[1m'; CYAN=$'\033[36m'; GREEN=$'\033[32m'; RED=$'\033[31m'; RESET=$'\033[0m'
else
  BOLD=""; CYAN=""; GREEN=""; RED=""; RESET=""
fi

banner() { printf '\n%s==== %s ====%s\n' "$BOLD" "$*" "$RESET"; }
ok()     { printf '%s✔ %s%s\n' "$GREEN" "$*" "$RESET"; }
fail()   { printf '%s✘ %s%s\n' "$RED" "$*" "$RESET" >&2; exit 1; }

# Print a command exactly as typed, then run it (clean for screenshots).
run() {
  printf '\n%s$ %s%s\n' "$CYAN" "$*" "$RESET"
  "$@"
}

install_hint() {
  case "$PLATFORM" in
    macos) echo "brew install $1" ;;
    *)     echo "see README, section 'Windows setup (WSL2)' / Linux install" ;;
  esac
}

docker_hint() {
  case "$PLATFORM" in
    macos) echo "start Docker Desktop: open -a Docker" ;;
    wsl)   echo "start Docker Desktop on Windows and enable Settings > Resources > WSL integration for this distro" ;;
    *)     echo "start the Docker daemon" ;;
  esac
}

require() {
  for cmd in "$@"; do
    command -v "$cmd" >/dev/null 2>&1 || fail "'$cmd' is not installed ($(install_hint "$cmd"))"
  done
}

require_docker() {
  require docker
  docker info >/dev/null 2>&1 || fail "Docker is not reachable: $(docker_hint)"
}

cluster_running() {
  minikube status >/dev/null 2>&1
}

require_cluster() {
  cluster_running || fail "Minikube is not running. Run scripts/01-start-cluster.sh first."
}

# Get the Service URL into the global SERVICE_URL.
#
# Why not just `URL=$(minikube service ... --url)`?
# On macOS and on Windows/WSL with the docker driver, `minikube service --url`
# opens a tunnel and KEEPS RUNNING; the URL (http://127.0.0.1:<port>) only
# works while it runs, so command substitution would hang forever. We start it
# in the background, read the first URL it prints, and stop it later with
# stop_tunnel. On native Linux the command prints the URL and exits by itself;
# this still works. (On WSL2, 127.0.0.1 URLs also open in the Windows browser.)
#
# Call it directly (start_service_url), never inside $(...): a subshell
# would lose TUNNEL_PID and the tunnel could not be stopped.
SERVICE_URL=""
TUNNEL_PID=""
TUNNEL_LOG=""
start_service_url() {
  TUNNEL_LOG="$(mktemp -t m351-tunnel.XXXXXX)"
  # Job control on -> the tunnel gets its own process group, so stop_tunnel
  # can also stop the ssh child that minikube starts on macOS.
  set -m
  minikube service "$SERVICE_NAME" --url >"$TUNNEL_LOG" 2>&1 &
  TUNNEL_PID=$!
  set +m
  SERVICE_URL=""
  for _ in $(seq 1 30); do
    SERVICE_URL="$(grep -Eo 'http://[0-9.]+:[0-9]+' "$TUNNEL_LOG" | head -n 1 || true)"
    [ -n "$SERVICE_URL" ] && break
    sleep 1
  done
  if [ -z "$SERVICE_URL" ]; then
    cat "$TUNNEL_LOG" >&2 || true
    stop_tunnel
    fail "could not get the Service URL (try: minikube service $SERVICE_NAME --url)"
  fi
}

stop_tunnel() {
  if [ -n "${TUNNEL_PID:-}" ] && kill -0 "$TUNNEL_PID" 2>/dev/null; then
    kill -INT -- "-$TUNNEL_PID" 2>/dev/null || kill -INT "$TUNNEL_PID" 2>/dev/null || true
    sleep 1
    kill -TERM -- "-$TUNNEL_PID" 2>/dev/null || true
    wait "$TUNNEL_PID" 2>/dev/null || true
  fi
  if [ -n "${TUNNEL_LOG:-}" ]; then rm -f "$TUNNEL_LOG"; fi
  TUNNEL_PID=""
}
