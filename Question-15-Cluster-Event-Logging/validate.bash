#!/bin/bash
# Validation script for Question 15 - Cluster Event Logging
set -uo pipefail

PASS=0
FAIL=0
TOTAL=0

check() {
  local description="$1"
  shift
  TOTAL=$((TOTAL + 1))
  if "$@" >/dev/null 2>&1; then
    echo "  PASS: $description"
    PASS=$((PASS + 1))
  else
    echo "  FAIL: $description"
    FAIL=$((FAIL + 1))
  fi
}

# squeeze whitespace (openssl pads single-digit days with two spaces)
norm() { tr -s '[:space:]' ' ' | sed 's/^ //; s/ $//'; }
export -f norm

echo "======================================"
echo " Validating Question 15: Cluster Event Logging"
echo "======================================"

read -r DS OLD < /root/.cka-sima/q15-target
CP=$(kubectl get nodes -l node-role.kubernetes.io/control-plane -o jsonpath='{.items[0].metadata.name}')
NEW=$(kubectl -n kube-system get pod -o jsonpath='{range .items[*]}{.metadata.name} {.spec.nodeName}{"\n"}{end}' | awk -v ds="$DS" -v n="$CP" '$1 ~ "^"ds"-" && $2==n {print $1}' | sed -n 1p)
export DS OLD NEW
echo "  (target DaemonSet: $DS, original Pod: $OLD, current Pod: $NEW)"
check "/course/15/cluster_events.sh lists events of all Namespaces" \
  bash -c 'grep -qE "kubectl\s+get\s+(events|event|ev)\b" /course/15/cluster_events.sh && grep -qE -- "(-A|--all-namespaces)" /course/15/cluster_events.sh'
check "cluster_events.sh sorts by metadata.creationTimestamp" \
  bash -c 'grep -qE -- "--sort-by[= ].?\{?\.metadata\.creationTimestamp\}?" /course/15/cluster_events.sh'
check "cluster_events.sh runs successfully" bash -c 'sh /course/15/cluster_events.sh >/dev/null'
check "The original Pod $OLD has been deleted" bash -c '! kubectl -n kube-system get pod "$OLD"'
check "/course/15/pod_kill.log contains the events of the Pod deletion (Killing + recreation)" \
  bash -c 'grep -q "Killing" /course/15/pod_kill.log && grep -qE "SuccessfulCreate|Scheduled" /course/15/pod_kill.log && grep -q "$DS" /course/15/pod_kill.log'
check "The container of the new Pod $NEW was killed (restartCount >= 1)" \
  bash -c '[[ "$(kubectl -n kube-system get pod "$NEW" -o jsonpath="{.status.containerStatuses[0].restartCount}")" -ge 1 ]]'
check "/course/15/container_kill.log contains the events of the container kill" \
  bash -c 'grep -qE "Created|Started|Pulled|BackOff|Killing" /course/15/container_kill.log && grep -q "$DS" /course/15/container_kill.log'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
