#!/usr/bin/env bash
# Task 5 - Delete one pod and show that Kubernetes recreates it.
#
# Usage: scripts/06-self-healing.sh [pod-name]   (default: the first app pod)
source "$(dirname "$0")/common.sh"

require kubectl
require_cluster

banner "Task 5 - Resilience (self-healing)"

pod_names() {
  kubectl get pods -l "app=$APP_NAME" \
    -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}' | sort
}

echo "Before deletion:"
run kubectl get pods
BEFORE="$(pod_names)"

POD="${1:-$(printf '%s\n' "$BEFORE" | head -n 1)}"
[ -n "$POD" ] || fail "no pod with label app=$APP_NAME found. Run scripts/03-deploy.sh first."
grep -qx "$POD" <<<"$BEFORE" || fail "pod '$POD' does not belong to $APP_NAME"

run kubectl delete pod "$POD"

echo
echo "Immediately after deletion:"
run kubectl get pods

# Wait until the deleted pod is gone and 3 pods are ready again.
printf '\nWaiting for the Deployment to be back to %s ready pods' "$REPLICAS"
for _ in $(seq 1 90); do
  ready="$(kubectl get deployment "$APP_NAME" -o jsonpath='{.status.readyReplicas}')"
  if [ "${ready:-0}" -ge "$REPLICAS" ] && ! grep -qx "$POD" <<<"$(pod_names)"; then break; fi
  printf '.'
  sleep 1
done
echo

echo
echo "After recovery:"
run kubectl get pods
run kubectl get deployment "$APP_NAME"

AFTER="$(pod_names)"
NEW="$(comm -13 <(printf '%s\n' "$BEFORE") <(printf '%s\n' "$AFTER"))"

# The ReplicaSet's events record the replacement it created.
echo
echo "ReplicaSet events (latest):"
kubectl get events --field-selector involvedObject.kind=ReplicaSet \
  --sort-by=.lastTimestamp 2>/dev/null | tail -n 4 || true

echo
echo "  deleted pod : $POD"
echo "  new pod(s)  : ${NEW:-none}"

ready="$(kubectl get deployment "$APP_NAME" -o jsonpath='{.status.readyReplicas}')"
if [ "${ready:-0}" -ge "$REPLICAS" ] && [ -n "$NEW" ]; then
  ok "Kubernetes replaced the deleted pod automatically: $ready/$REPLICAS copies running"
else
  fail "the Deployment did not recover to $REPLICAS ready pods in time (ready: ${ready:-0})"
fi
