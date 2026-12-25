#!/bin/bash
# Validation script for Question 12 - Schedule Pod on Controlplane Nodes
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
echo " Validating Question 12: Schedule Pod on Controlplane Nodes"
echo "======================================"

CP=$(kubectl get nodes -l node-role.kubernetes.io/control-plane -o jsonpath='{.items[0].metadata.name}')
export CP
P() { kubectl get pod pod1 -o jsonpath="$1"; }
export -f P
check "Pod pod1 exists with container pod1-container (httpd:2-alpine)" \
  bash -c '[[ "$(P "{.spec.containers[0].name} {.spec.containers[0].image}")" == "pod1-container httpd:2-alpine" ]]'
check "Pod pod1 tolerates the control-plane taint" \
  bash -c 'P "{.spec.tolerations[*].key}" | grep -q node-role.kubernetes.io/control-plane'
check "Pod pod1 is restricted to controlplane nodes (nodeSelector or required nodeAffinity)" \
  bash -c 'P "{.spec.nodeSelector} {.spec.affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution}" | grep -q node-role.kubernetes.io/control-plane'
check "Pod pod1 was not pinned with spec.nodeName by hand (scheduler placed it)" \
  bash -c 'kubectl get events --field-selector involvedObject.name=pod1,reason=Scheduled --no-headers 2>/dev/null | grep -q .'
check "Pod pod1 runs on the controlplane node $CP" \
  bash -c '[[ "$(P "{.spec.nodeName}")" == "$CP" && "$(P "{.status.phase}")" == "Running" ]]'
check "No new labels were added to nodes" \
  bash -c 'diff <(cat /root/.cka-sima/q12-node-labels) <(kubectl get nodes -o json | python3 -c "import sys,json; [print(n[\"metadata\"][\"name\"], \",\".join(sorted(n[\"metadata\"][\"labels\"]))) for n in json.load(sys.stdin)[\"items\"]]")'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
