#!/usr/bin/env bash
# Task 2 - Deploy the web app with 3 copies (declarative YAML).
source "$(dirname "$0")/common.sh"

require kubectl minikube
require_cluster

banner "Task 2 - Deploy the application ($REPLICAS copies)"

grep -q "${IMAGE%%:*}" <<<"$(minikube image ls)" \
  || fail "image $IMAGE is not in Minikube yet. Run scripts/02-build-image.sh first."

# Applies configmap.yaml, deployment.yaml, service.yaml (alphabetical order,
# so the ConfigMap exists before the pods that read it).
run kubectl apply -f "$K8S_DIR"

# Wait until the 3 pods are created, started and passing their readiness probe.
run kubectl rollout status "deployment/$APP_NAME" --timeout=180s

run kubectl get deployments
run kubectl get pods
run kubectl get pods -l "app=$APP_NAME" -o wide --show-labels

ready="$(kubectl get deployment "$APP_NAME" -o jsonpath='{.status.readyReplicas}')"
[ "${ready:-0}" -ge "$REPLICAS" ] || fail "only ${ready:-0}/$REPLICAS pods are ready"
ok "$ready/$REPLICAS copies of $APP_NAME are running and ready"
