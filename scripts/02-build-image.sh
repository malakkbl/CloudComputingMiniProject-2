#!/usr/bin/env bash
# Build the app image directly inside Minikube (same method as the practice
# part): the image is available to the cluster without any registry push.
source "$(dirname "$0")/common.sh"

require minikube
require_cluster

banner "Build the container image inside Minikube"

run minikube image build -t "$IMAGE" "$APP_DIR"

printf '\n%s$ minikube image ls | grep %s%s\n' "$CYAN" "${IMAGE%%:*}" "$RESET"
minikube image ls | grep "${IMAGE%%:*}" || fail "image $IMAGE not found in Minikube"
ok "Image $IMAGE is available to the cluster"
