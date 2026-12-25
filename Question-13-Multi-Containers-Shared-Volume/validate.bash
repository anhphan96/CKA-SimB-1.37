#!/bin/bash
# Validation script for Question 13 - Multi Containers and Pod shared Volume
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
echo " Validating Question 13: Multi Containers and Pod shared Volume"
echo "======================================"

P() { kubectl get pod multi-container-playground -o jsonpath="$1"; }
export -f P
check "Pod multi-container-playground has containers c1 c2 c3" \
  bash -c '[[ "$(P "{.spec.containers[*].name}")" == "c1 c2 c3" ]]'
check "Images: c1 nginx:1-alpine, c2/c3 busybox:1" \
  bash -c '[[ "$(P "{.spec.containers[*].image}")" == "nginx:1-alpine busybox:1 busybox:1" ]]'
check "Pod has an emptyDir volume mounted into all 3 containers" \
  bash -c 'V=$(P "{.spec.volumes[?(@.emptyDir)].name}"); [[ -n "$V" ]] && for c in 0 1 2; do P "{.spec.containers[$c].volumeMounts[*].name}" | grep -qw "$V" || exit 1; done'
check "c1 env MY_NODE_NAME comes from fieldRef spec.nodeName" \
  bash -c '[[ "$(P "{.spec.containers[0].env[?(@.name==\"MY_NODE_NAME\")].valueFrom.fieldRef.fieldPath}")" == "spec.nodeName" ]]'
check "All containers ready (waits up to 90s)" \
  kubectl wait pod multi-container-playground --for=condition=Ready --timeout=$((FAIL ? 3 : 90))s
check "MY_NODE_NAME inside c1 equals the node name" \
  bash -c '[[ "$(kubectl exec multi-container-playground -c c1 -- printenv MY_NODE_NAME)" == "$(P "{.spec.nodeName}")" ]]'
check "c2 writes date.log into the shared volume" \
  bash -c 'M=$(P "{.spec.containers[1].volumeMounts[0].mountPath}"); kubectl exec multi-container-playground -c c2 -- test -s $M/date.log'
check "c3 logs show the dates (growing)" \
  bash -c 'A=$(kubectl logs multi-container-playground -c c3 | wc -l); sleep 3; B=$(kubectl logs multi-container-playground -c c3 | wc -l); [[ $A -gt 0 && $B -gt $A ]] && kubectl logs multi-container-playground -c c3 --tail=1 | grep -qE "[0-9]{2}:[0-9]{2}:[0-9]{2}"'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
