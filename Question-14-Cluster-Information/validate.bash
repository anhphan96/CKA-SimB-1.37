#!/bin/bash
# Validation script for Question 14 - Find out Cluster Information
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
echo " Validating Question 14: Find out Cluster Information"
echo "======================================"

F=/course/14/cluster-info
CPN=$(kubectl get nodes -l node-role.kubernetes.io/control-plane --no-headers | wc -l)
WN=$(kubectl get nodes -l '!node-role.kubernetes.io/control-plane' --no-headers | wc -l)
CIDR=$(grep -oP '(?<=--service-cluster-ip-range=)\S+' /etc/kubernetes/manifests/kube-apiserver.yaml)
CONF=$(ls /etc/cni/net.d/ | grep -E '\.conf(list)?$' | sort | sed -n 1p)
CNI=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["name"])' "/etc/cni/net.d/$CONF" 2>/dev/null || echo "${CONF%%.*}")
CP=$(kubectl get nodes -l node-role.kubernetes.io/control-plane -o jsonpath='{.items[0].metadata.name}')
export F CPN WN CIDR CONF CNI CP
ans() { grep -E "^\s*$1\s*:" "$F" | head -1 | cut -d: -f2- | sed 's/^\s*//; s/\s*$//'; }
export -f ans
check "$F exists" test -s "$F"
check "1: $CPN controlplane node(s)" bash -c '[[ "$(ans 1)" == "$CPN" ]]'
check "2: $WN worker node(s)" bash -c '[[ "$(ans 2)" == "$WN" ]]'
check "3: Service CIDR $CIDR" bash -c '[[ "$(ans 3)" == "$CIDR" ]]'
check "4: CNI $CNI and config file /etc/cni/net.d/$CONF" \
  bash -c 'ans 4 | grep -qi "$CNI" && ans 4 | grep -qF "/etc/cni/net.d/$CONF"'
check "5: static Pod suffix -$CP" bash -c '[[ "$(ans 5)" == "-$CP" ]]'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
