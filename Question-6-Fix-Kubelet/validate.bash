#!/bin/bash
# Validation script for Question 6 - Fix Kubelet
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
echo " Validating Question 6: Fix Kubelet"
echo "======================================"

CP=$(kubectl get nodes -l node-role.kubernetes.io/control-plane -o jsonpath='{.items[0].metadata.name}')
DROPIN=$(cat /root/.cka-sima/q6-dropin 2>/dev/null || systemctl show kubelet -p DropInPaths --value | tr ' ' '\n' | grep 10-kubeadm.conf)
export CP DROPIN
check "kubelet service is active" systemctl is-active --quiet kubelet
check "ExecStart uses the real kubelet binary ($(command -v kubelet))" \
  bash -c 'grep -qE "^ExecStart=$(command -v kubelet)(\s|$)" "$DROPIN"'
check "Controlplane node $CP is Ready (waits up to 90s)" \
  kubectl wait node "$CP" --for=condition=Ready --timeout=$((FAIL ? 3 : 90))s
check "Pod success (nginx:1-alpine) exists in default" \
  bash -c '[[ "$(kubectl get pod success -o jsonpath="{.spec.containers[0].image}")" == "nginx:1-alpine" ]]'
check "Pod success is Running (waits up to 60s)" \
  kubectl wait pod success --for=condition=Ready --timeout=$((FAIL ? 3 : 60))s

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
