#!/bin/bash
# Validation script for Question 11 - Create Secret and mount into Pod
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
echo " Validating Question 11: Create Secret and mount into Pod"
echo "======================================"

P() { kubectl -n secret get pod secret-pod -o jsonpath="$1"; }
export -f P
check "Namespace secret exists" kubectl get ns secret
check "Pod secret-pod (busybox:1) is Running" \
  bash -c '[[ "$(P "{.spec.containers[0].image} {.status.phase}")" == "busybox:1 Running" ]]'
check "Secret secret1 exists in Namespace secret with the data from /course/11/secret1.yaml" \
  bash -c '[[ "$(kubectl -n secret get secret secret1 -o jsonpath="{.data.halt}")" == "$(grep -E "^\s+halt:" /course/11/secret1.yaml | awk "{print \$2}")" ]]'
check "secret1 is mounted read-only at /tmp/secret1" \
  bash -c 'V=$(P "{.spec.volumes[?(@.secret.secretName==\"secret1\")].name}"); [[ -n "$V" ]] && [[ "$(P "{.spec.containers[0].volumeMounts[?(@.name==\"$V\")].mountPath} {.spec.containers[0].volumeMounts[?(@.name==\"$V\")].readOnly}")" == "/tmp/secret1 true" ]]'
check "/tmp/secret1/halt is readable inside the Pod" \
  bash -c 'kubectl -n secret exec secret-pod -- cat /tmp/secret1/halt | grep -q halt'
check "Secret secret2 contains user=user1 and pass=1234" \
  bash -c '[[ "$(kubectl -n secret get secret secret2 -o jsonpath="{.data.user}" | base64 -d) $(kubectl -n secret get secret secret2 -o jsonpath="{.data.pass}" | base64 -d)" == "user1 1234" ]]'
check "APP_USER / APP_PASS come from secret2 via secretKeyRef" \
  bash -c '[[ "$(P "{.spec.containers[0].env[?(@.name==\"APP_USER\")].valueFrom.secretKeyRef.name} {.spec.containers[0].env[?(@.name==\"APP_PASS\")].valueFrom.secretKeyRef.name}")" == "secret2 secret2" ]]'
check "Inside the container: APP_USER=user1 and APP_PASS=1234" \
  bash -c 'E=$(kubectl -n secret exec secret-pod -- env); grep -qx "APP_USER=user1" <<< "$E" && grep -qx "APP_PASS=1234" <<< "$E"'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
