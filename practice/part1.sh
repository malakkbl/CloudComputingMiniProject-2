#!/usr/bin/env bash
# Part 1 - Kubernetes Objects (Tasks 1 to 4 of the assignment PDF).
# Runs the PDF's commands in order and pauses after each step.
# Safe to re-run: objects that already exist are not created twice.
source "$(dirname "$0")/common-practice.sh"

require kubectl minikube
require_docker
require_cluster

# ---------------------------------------------------------------- Task 1
step "Part 1 - Task 1: Deployment + NodePort Service with nginx"
run docker info
run kubectl version

if exists deployment m351-deployment; then
  echo "deployment m351-deployment already exists (skipping create)"
else
  run kubectl create deployment m351-deployment --image=nginx
fi
if exists service my-m351-service1; then
  echo "service my-m351-service1 already exists (skipping expose)"
else
  run kubectl expose deployment m351-deployment --port=80 --type=NodePort --name=my-m351-service1
fi
run kubectl get services
pause

# ---------------------------------------------------------------- Task 2
step "Part 1 - Task 2: Pods and labels"
kubectl rollout status deployment/m351-deployment --timeout=180s >/dev/null
run kubectl get pods

# The pod name is generated; `kubectl create deployment` labels pods app=m351-deployment.
POD="$(kubectl get pods -l app=m351-deployment -o jsonpath='{.items[0].metadata.name}')"
[ -n "$POD" ] || fail "no pod found for m351-deployment"
echo "Using pod: $POD"

run kubectl get pod "$POD" --show-labels
if [ "$(kubectl get pod "$POD" -o jsonpath='{.metadata.labels.environment}')" = "deployment" ]; then
  echo "pod already labelled environment=deployment (skipping label)"
else
  run kubectl label pods "$POD" environment=deployment
fi
run kubectl get pod "$POD" --show-labels
pause

if exists pod m351-2; then
  echo "pod m351-2 already exists (skipping run)"
else
  run kubectl run m351-2 --image=nginx --restart=Never
fi
kubectl wait --for=condition=Ready pod/m351-2 --timeout=120s >/dev/null
run kubectl logs m351-2
echo
echo "Note the several 'start worker process' lines: nginx starts one worker per CPU core."
pause

# ---------------------------------------------------------------- Task 3
step "Part 1 - Task 3: StatefulSet"
run cat "$PRACTICE_DIR/statefulset.yaml"
run kubectl apply -f "$PRACTICE_DIR/statefulset.yaml"
echo "Pods and volumes are created one after the other (can take ~1 min)..."
run kubectl rollout status statefulset/my-statefulset --timeout=300s
run kubectl get statefulsets
run kubectl get pvc
run kubectl get pods -l app=nginx
pause

# ---------------------------------------------------------------- Task 4
step "Part 1 - Task 4: DaemonSet"
run cat "$PRACTICE_DIR/daemonset.yaml"
run kubectl apply -f "$PRACTICE_DIR/daemonset.yaml"
run kubectl rollout status daemonset/my-daemonset --timeout=180s
run kubectl get daemonsets
echo
echo "On Minikube (one node) DESIRED = CURRENT = READY = 1."

ok "Part 1 done. Remove its objects with: bash practice/cleanup-practice.sh"
