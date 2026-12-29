#!/usr/bin/env bash
# Task 1 - Start the single-node Minikube cluster and show it is ready.
source "$(dirname "$0")/common.sh"

require minikube kubectl
require_docker

banner "Task 1 - Start Minikube (single node)"
ok "Docker is running (platform: $PLATFORM)"

run minikube start --driver=docker
run minikube status
run kubectl get nodes

# The node can take a few seconds to become Ready after start.
kubectl wait --for=condition=Ready node/minikube --timeout=120s >/dev/null
ok "Node 'minikube' is Ready (control plane + worker on one node)"
