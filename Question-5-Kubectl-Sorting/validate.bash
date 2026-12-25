#!/bin/bash
# Validation script for Question 5 - Kubectl sorting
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
echo " Validating Question 5: Kubectl sorting"
echo "======================================"

re_all='(-A|--all-namespaces)'
export re_all
check "/course/5/find_pods.sh exists" test -s /course/5/find_pods.sh
check "find_pods.sh: kubectl get pod(s) for all Namespaces" \
  bash -c 'grep -qE "kubectl\s+get\s+(po|pod|pods)\b" /course/5/find_pods.sh && grep -qE -- "$re_all" /course/5/find_pods.sh'
check "find_pods.sh sorts by metadata.creationTimestamp" \
  bash -c 'grep -qE -- "--sort-by[= ].?\{?\.metadata\.creationTimestamp\}?" /course/5/find_pods.sh'
check "/course/5/find_pods_uid.sh exists" test -s /course/5/find_pods_uid.sh
check "find_pods_uid.sh: kubectl get pod(s) for all Namespaces" \
  bash -c 'grep -qE "kubectl\s+get\s+(po|pod|pods)\b" /course/5/find_pods_uid.sh && grep -qE -- "$re_all" /course/5/find_pods_uid.sh'
check "find_pods_uid.sh sorts by metadata.uid" \
  bash -c 'grep -qE -- "--sort-by[= ].?\{?\.metadata\.uid\}?" /course/5/find_pods_uid.sh'
check "Both scripts run successfully" \
  bash -c 'sh /course/5/find_pods.sh >/dev/null && sh /course/5/find_pods_uid.sh >/dev/null'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
