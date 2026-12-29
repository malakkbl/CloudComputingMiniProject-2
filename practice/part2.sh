#!/usr/bin/env bash
# Part 2 - Creating Pods & Load-balancing (Tasks 1 to 5 of the assignment PDF).
# Clones IBM's CC201 lab, applies the PDF's three Minikube patches, then runs
# the PDF's commands in order, pausing after each step.
source "$(dirname "$0")/common-practice.sh"

require git perl curl kubectl minikube
require_docker
require_cluster

LAB_DIR="$PRACTICE_DIR/CC201/labs/2_IntroKubernetes"
PROXY_PID=""
stop_proxy() {
  if [ -n "$PROXY_PID" ] && kill -0 "$PROXY_PID" 2>/dev/null; then
    kill "$PROXY_PID" 2>/dev/null || true
    wait "$PROXY_PID" 2>/dev/null || true
  fi
}
trap stop_proxy EXIT

# ---------------------------------------------------------------- Setup
step "Part 2 - Setup: clone the lab and adapt it to Minikube"
if [ -d "$PRACTICE_DIR/CC201" ]; then
  echo "CC201 already cloned (skipping clone)"
else
  (cd "$PRACTICE_DIR" && run git clone https://github.com/ibm-developer-skills-network/CC201.git)
fi
cd "$LAB_DIR"
run ls

# The three patches from the PDF (they do nothing if already applied):
# node 9.4 -> node 20, local image instead of IBM registry, no pull,
# bigger CPU/memory limits, no IBM pull secret.
run perl -pi -e 's|node:9.4.0-alpine|node:20-alpine|' Dockerfile
run perl -pi -e 's|us.icr.io/<my_namespace>/hello-world:1|hello-world:1|; s|imagePullPolicy: Always|imagePullPolicy: IfNotPresent|; s|cpu: 2m|cpu: 100m|; s|memory: 30Mi|memory: 128Mi|' hello-world-apply.yaml hello-world-create.yaml
run perl -0pi -e 's/\n\s*imagePullSecrets:\n\s*- name: icr//' hello-world-apply.yaml hello-world-create.yaml
pause

# ---------------------------------------------------------------- Task 1
step "Part 2 - Task 1: More with the kubectl CLI"
run kubectl config get-clusters
run kubectl config get-contexts
run kubectl get pods
pause

# ---------------------------------------------------------------- Task 2
step "Part 2 - Task 2: Pod with an imperative command"
run minikube status
run cat Dockerfile
run minikube image build -t hello-world:1 .
printf '\n%s$ minikube image ls | grep hello-world%s\n' "$CYAN" "$RESET"
minikube image ls | grep hello-world || fail "image hello-world:1 not found in Minikube"

exists pod hello-world && kubectl delete pod hello-world >/dev/null
run kubectl run hello-world --image=hello-world:1
kubectl wait --for=condition=Ready pod/hello-world --timeout=120s >/dev/null
run kubectl get pods -o wide
run kubectl describe pod hello-world
pause
run kubectl delete pod hello-world
run kubectl get pods
pause

# ---------------------------------------------------------------- Task 3
step "Part 2 - Task 3: Pod with imperative object configuration"
run cat hello-world-create.yaml
run kubectl create -f hello-world-create.yaml
kubectl wait --for=condition=Ready pod/hello-world --timeout=120s >/dev/null
run kubectl get pods
run kubectl delete pod hello-world
run kubectl get pods
pause

# ---------------------------------------------------------------- Task 4
step "Part 2 - Task 4: Deployment with a declarative command"
run cat hello-world-apply.yaml
run kubectl apply -f hello-world-apply.yaml
kubectl rollout status deployment/hello-world --timeout=180s >/dev/null
run kubectl get deployments
run kubectl get pods
pause

# The deployment labels its pods run=hello-world.
POD="$(kubectl get pods -l run=hello-world -o jsonpath='{.items[0].metadata.name}')"
echo "Deleting pod: $POD"
printf '\n%s$ kubectl delete pod %s && kubectl get pods%s\n' "$CYAN" "$POD" "$RESET"
kubectl delete pod "$POD" && kubectl get pods
kubectl rollout status deployment/hello-world --timeout=180s >/dev/null
echo
echo "A replacement pod was created to keep 3 replicas:"
run kubectl get pods
pause

# ---------------------------------------------------------------- Task 5
step "Part 2 - Task 5: Load balancing the application"
run kubectl expose deployment/hello-world
run kubectl get services

# The PDF runs `kubectl proxy` in a second terminal; here it runs in the
# background and is stopped at the end (same effect, step 7).
printf '\n%s$ kubectl proxy   (in the background)%s\n' "$CYAN" "$RESET"
kubectl proxy >/dev/null 2>&1 &
PROXY_PID=$!
URL="localhost:8001/api/v1/namespaces/default/services/hello-world/proxy/"
for _ in $(seq 1 20); do curl -s -o /dev/null "localhost:8001/version" && break; sleep 0.5; done

run curl -L "$URL"
# shellcheck disable=SC2016  # printed literally, on purpose
printf '\n%s$ for i in $(seq 10); do curl -L %s; done%s\n' "$CYAN" "$URL" "$RESET"
for _ in $(seq 10); do curl -s -L "$URL"; done
echo
echo "Several pod names appear: the Service balances requests across the 3 replicas."
pause

run kubectl delete deployment/hello-world service/hello-world
stop_proxy
ok "Part 2 done (proxy stopped, deployment and service deleted)."
