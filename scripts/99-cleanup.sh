#!/usr/bin/env bash
# Remove everything this project created.
#
# Usage: scripts/99-cleanup.sh            delete the app (ConfigMap, Deployment, Service)
#        scripts/99-cleanup.sh --stop     ... and stop Minikube
#        scripts/99-cleanup.sh --delete   ... and delete the Minikube cluster entirely
source "$(dirname "$0")/common.sh"

require kubectl minikube

banner "Clean up"

if cluster_running; then
  run kubectl delete -f "$K8S_DIR" --ignore-not-found
  minikube image rm "$IMAGE" >/dev/null 2>&1 || true
  ok "Application resources removed"
else
  echo "Minikube is not running: nothing to delete inside the cluster."
fi

case "${1:-}" in
  --stop)   run minikube stop ;;
  --delete) run minikube delete ;;
  "")       ;;
  *)        fail "unknown option '$1' (use --stop or --delete)" ;;
esac
