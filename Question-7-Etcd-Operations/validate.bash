#!/bin/bash
# Validation script for Question 7 - Etcd Operations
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
echo " Validating Question 7: Etcd Operations"
echo "======================================"

CP=$(kubectl get nodes -l node-role.kubernetes.io/control-plane -o jsonpath='{.items[0].metadata.name}')
export CP
check "/course/7/etcd-version exists" test -s /course/7/etcd-version
check "etcd-version contains the output of 'etcd --version' of the running etcd" \
  bash -c 'diff -wB <(kubectl -n kube-system exec etcd-$CP -- etcd --version) /course/7/etcd-version'
check "/course/7/etcd-snapshot.db exists" test -s /course/7/etcd-snapshot.db
check "Snapshot is a valid etcd snapshot (etcdutl snapshot status)" \
  etcdutl snapshot status /course/7/etcd-snapshot.db

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
