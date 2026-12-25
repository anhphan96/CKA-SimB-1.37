#!/bin/bash
# Validation script for Question 4 - Pod Ready if Service is reachable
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
echo " Validating Question 4: Pod Ready if Service is reachable"
echo "======================================"

P1=ready-if-service-ready
export P1
check "Pod $P1 exists with image nginx:1-alpine" \
  bash -c '[[ "$(kubectl get pod $P1 -o jsonpath="{.spec.containers[0].image}")" == "nginx:1-alpine" ]]'
check "LivenessProbe executes 'true'" \
  bash -c 'kubectl get pod $P1 -o jsonpath="{.spec.containers[0].livenessProbe.exec.command}" | grep -q "true"'
check "ReadinessProbe checks http://service-am-i-ready:80 via exec" \
  bash -c 'kubectl get pod $P1 -o jsonpath="{.spec.containers[0].readinessProbe.exec.command}" | grep -q "service-am-i-ready"'
check "Pod am-i-ready exists (nginx:1-alpine, label id=cross-server-ready)" \
  bash -c '[[ "$(kubectl get pod am-i-ready -o jsonpath="{.spec.containers[0].image} {.metadata.labels.id}")" == "nginx:1-alpine cross-server-ready" ]]'
check "Service service-am-i-ready has am-i-ready as endpoint" \
  bash -c 'kubectl get endpointslice -l kubernetes.io/service-name=service-am-i-ready -o jsonpath="{.items[*].endpoints[*].addresses[*]}" | grep -qw "$(kubectl get pod am-i-ready -o jsonpath="{.status.podIP}")"'
check "Pod $P1 is Ready (waits up to 60s)" \
  kubectl wait pod $P1 --for=condition=Ready --timeout=$((FAIL ? 3 : 60))s

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
