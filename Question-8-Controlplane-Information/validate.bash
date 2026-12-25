#!/bin/bash
# Validation script for Question 8 - Get Controlplane Information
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
echo " Validating Question 8: Get Controlplane Information"
echo "======================================"

F=/course/8/controlplane-components.txt
export F
line() { grep -iE "^\s*$1\s*:" "$F" | head -1 | cut -d: -f2- | tr -s ' ' | sed 's/^ //; s/ $//' | tr 'A-Z' 'a-z'; }
export -f line
check "$F exists" test -s "$F"
check "kubelet: process"                bash -c '[[ "$(line kubelet)" == "process" ]]'
check "kube-apiserver: static-pod"      bash -c '[[ "$(line kube-apiserver)" == "static-pod" ]]'
check "kube-scheduler: static-pod"      bash -c '[[ "$(line kube-scheduler)" == "static-pod" ]]'
check "kube-controller-manager: static-pod" bash -c '[[ "$(line kube-controller-manager)" == "static-pod" ]]'
check "etcd: static-pod"                bash -c '[[ "$(line etcd)" == "static-pod" ]]'
check "dns: pod coredns"                bash -c '[[ "$(line dns)" == "pod coredns" ]]'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
