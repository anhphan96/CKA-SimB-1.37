#!/bin/bash
# Validation script for Question 9 - Kill Scheduler, Manual Scheduling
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
echo " Validating Question 9: Kill Scheduler, Manual Scheduling"
echo "======================================"

CP=$(kubectl get nodes -l node-role.kubernetes.io/control-plane -o jsonpath='{.items[0].metadata.name}')
export CP
check "kube-scheduler manifest is back in /etc/kubernetes/manifests" test -f /etc/kubernetes/manifests/kube-scheduler.yaml
check "kube-scheduler Pod is Running" \
  bash -c '[[ "$(kubectl -n kube-system get pod kube-scheduler-$CP -o jsonpath="{.status.phase}")" == "Running" ]]'
check "Pod manual-schedule (httpd:2-alpine) exists" \
  bash -c '[[ "$(kubectl get pod manual-schedule -o jsonpath="{.spec.containers[0].image}")" == "httpd:2-alpine" ]]'
check "manual-schedule runs on the controlplane node $CP" \
  bash -c '[[ "$(kubectl get pod manual-schedule -o jsonpath="{.spec.nodeName}")" == "$CP" ]]'
check "manual-schedule is Running" \
  bash -c '[[ "$(kubectl get pod manual-schedule -o jsonpath="{.status.phase}")" == "Running" ]]'
check "manual-schedule has no tolerations for the controlplane taint (it bypassed the scheduler)" \
  bash -c '! kubectl get pod manual-schedule -o jsonpath="{.spec.tolerations[*].key}" | grep -q control-plane'
check "Pod manual-schedule2 (httpd:2-alpine) is Running on a worker node (scheduled by kube-scheduler)" \
  bash -c 'N=$(kubectl get pod manual-schedule2 -o jsonpath="{.spec.nodeName}"); [[ -n "$N" && "$N" != "$CP" && "$(kubectl get pod manual-schedule2 -o jsonpath="{.status.phase}")" == "Running" ]]'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
