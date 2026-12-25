#!/bin/bash
# Validation script for Question 2 - Create a Static Pod and Service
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
echo " Validating Question 2: Create a Static Pod and Service"
echo "======================================"

CP=$(kubectl get nodes -l node-role.kubernetes.io/control-plane -o jsonpath='{.items[0].metadata.name}')
P=my-static-pod-$CP
export CP P

check "Static Pod $P exists in default and is mirrored from node $CP" \
  bash -c '[[ "$(kubectl get pod $P -o jsonpath="{.metadata.ownerReferences[0].kind}/{.spec.nodeName}")" == "Node/$CP" ]]'
check "Manifest my-static-pod is in /etc/kubernetes/manifests" \
  bash -c 'grep -lq "name: my-static-pod" /etc/kubernetes/manifests/*.yaml'
check "Image is nginx:1-alpine" \
  bash -c '[[ "$(kubectl get pod $P -o jsonpath="{.spec.containers[0].image}")" == "nginx:1-alpine" ]]'
check "Requests cpu 10m / memory 20Mi (container or Pod level)" \
  bash -c 'R=$(kubectl get pod $P -o jsonpath="{.spec.containers[0].resources.requests.cpu}/{.spec.containers[0].resources.requests.memory}{.spec.resources.requests.cpu}/{.spec.resources.requests.memory}"); [[ "$R" == "10m/20Mi/" || "$R" == "/10m/20Mi" ]]'
check "Pod is Running" \
  bash -c '[[ "$(kubectl get pod $P -o jsonpath="{.status.phase}")" == "Running" ]]'
check "Service static-pod-service is NodePort on port 80" \
  bash -c '[[ "$(kubectl get svc static-pod-service -o jsonpath="{.spec.type} {.spec.ports[0].port}")" == "NodePort 80" ]]'
check "Service has exactly one endpoint (the static Pod)" \
  bash -c '[[ "$(kubectl get endpointslice -l kubernetes.io/service-name=static-pod-service -o jsonpath="{.items[*].endpoints[*].addresses[*]}")" == "$(kubectl get pod $P -o jsonpath="{.status.podIP}")" ]]'
check "curl <controlplane-ip>:<nodePort> returns the nginx page" \
  bash -c 'IP=$(kubectl get node $CP -o jsonpath="{.status.addresses[?(@.type==\"InternalIP\")].address}"); NP=$(kubectl get svc static-pod-service -o jsonpath="{.spec.ports[0].nodePort}"); curl -s -m 5 $IP:$NP | grep -q "Welcome to nginx"'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
