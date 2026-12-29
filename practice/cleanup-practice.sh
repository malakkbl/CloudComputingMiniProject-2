#!/usr/bin/env bash
# Remove every object created by practice/part1.sh and practice/part2.sh, so they
# don't appear in `kubectl get pods` during the project screenshots.
# The project's own objects (m351-web...) are not touched.
source "$(dirname "$0")/common-practice.sh"

require kubectl minikube
require_cluster

step "Clean up the practice objects"

# Part 1
run kubectl delete deployment m351-deployment --ignore-not-found
run kubectl delete service my-m351-service1 --ignore-not-found
run kubectl delete pod m351-2 --ignore-not-found
run kubectl delete statefulset my-statefulset --ignore-not-found
# Deleting a StatefulSet keeps its volumes on purpose: remove the claims too.
run kubectl delete pvc www-my-statefulset-0 www-my-statefulset-1 www-my-statefulset-2 --ignore-not-found
run kubectl delete daemonset my-daemonset --ignore-not-found

# Part 2 (in case part2.sh was interrupted)
run kubectl delete deployment hello-world --ignore-not-found
run kubectl delete service hello-world --ignore-not-found
run kubectl delete pod hello-world --ignore-not-found

run kubectl get all
ok "Practice objects removed"
