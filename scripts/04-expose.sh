#!/usr/bin/env bash
# Task 3 - Show the Service and make the app reachable from the laptop.
#
# Note for macOS (docker driver): `minikube service --url` keeps a tunnel open
# and the URL only works while it runs. This script keeps it open until you
# press Enter, so you can also open the URL in a browser.
source "$(dirname "$0")/common.sh"

require kubectl minikube curl
require_cluster
trap stop_tunnel EXIT

banner "Task 3 - Expose the application"

run kubectl get services

printf '\n%s$ minikube service %s --url%s\n' "$CYAN" "$SERVICE_NAME" "$RESET"
start_service_url
echo "$SERVICE_URL"

run curl -s "$SERVICE_URL"
ok "The app answers at $SERVICE_URL"

if [ -t 0 ]; then
  printf '\nOpen %s in your browser (or curl it from another terminal).\n' "$SERVICE_URL"
  printf 'Press Enter to close the tunnel... '
  read -r _
fi
