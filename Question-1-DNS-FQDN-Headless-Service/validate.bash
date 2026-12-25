#!/bin/bash
# Validation script for Question 1 - DNS / FQDN / Headless Service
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
echo " Validating Question 1: DNS / FQDN / Headless Service"
echo "======================================"

cm() { kubectl -n lima-control get cm control-config -o jsonpath="{.data.$1}" | sed 's/\.$//'; }
export -f cm

check "DNS_1 = kubernetes.default.svc.cluster.local" bash -c '[[ "$(cm DNS_1)" == "kubernetes.default.svc.cluster.local" ]]'
check "DNS_2 = department.lima-workload.svc.cluster.local" bash -c '[[ "$(cm DNS_2)" == "department.lima-workload.svc.cluster.local" ]]'
check "DNS_3 = section100.section.lima-workload.svc.cluster.local" bash -c '[[ "$(cm DNS_3)" == "section100.section.lima-workload.svc.cluster.local" ]]'
check "DNS_4 = 1-2-3-4.kube-system.pod.cluster.local" bash -c '[[ "$(cm DNS_4)" == "1-2-3-4.kube-system.pod.cluster.local" ]]'
check "Deployment controller has all replicas ready (waits up to 90s)" \
  timeout --foreground $((FAIL ? 3 : 90)) bash -c 'until [[ "$(kubectl -n lima-control get deploy controller -o jsonpath="{.status.readyReplicas}/{.spec.replicas}")" == "2/2" && "$(kubectl -n lima-control get deploy controller -o jsonpath="{.status.updatedReplicas}")" == "2" ]]; do sleep 3; done'
check "Controller Pods were restarted after the ConfigMap change (no FAILED in logs)" \
  bash -c '! kubectl -n lima-control logs deploy/controller --tail=200 | grep -q FAILED'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
