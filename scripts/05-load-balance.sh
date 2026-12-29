#!/usr/bin/env bash
# Task 4 - Prove that the Service spreads requests across the copies.
#
# Usage: scripts/05-load-balance.sh [number-of-requests]   (default 10)
#
# Each curl opens a NEW TCP connection, and kube-proxy picks a backend pod per
# connection, so successive requests land on different pods. (A browser keeps
# its connection open, which is why refreshing may show the same pod a few
# times in a row: that is keep-alive, not a lack of load balancing.)
source "$(dirname "$0")/common.sh"

N="${1:-10}"
case "$N" in ''|*[!0-9]*) fail "number of requests must be a positive integer" ;; esac

require kubectl minikube curl
require_cluster
trap stop_tunnel EXIT

banner "Task 4 - Automatic load balancing ($N requests)"

run kubectl get pods -l "app=$APP_NAME"

printf '\n%s$ minikube service %s --url%s\n' "$CYAN" "$SERVICE_NAME" "$RESET"
start_service_url
echo "$SERVICE_URL"

OUT="$(mktemp -t m351-lb.XXXXXX)"
# shellcheck disable=SC2016  # printed literally, on purpose
printf '\n%s$ for i in $(seq 1 %s); do curl -s %s; done%s\n' "$CYAN" "$N" "$SERVICE_URL" "$RESET"
for _ in $(seq 1 "$N"); do
  curl -s "$SERVICE_URL" | tee -a "$OUT"
done

banner "Requests handled per pod"
grep -Eo 'served by pod: [^ |]+' "$OUT" | sed 's/served by pod: //' | sort | uniq -c \
  | awk '{ printf "  %-45s %s request(s)\n", $2, $1 }'

distinct="$(grep -Eo 'served by pod: [^ |]+' "$OUT" | sort -u | wc -l | tr -d ' ')"
rm -f "$OUT"

if [ "$distinct" -ge 2 ]; then
  ok "Responses came from $distinct different pods: traffic is load balanced"
else
  fail "all responses came from one pod; run again or with more requests (e.g. 30)"
fi
