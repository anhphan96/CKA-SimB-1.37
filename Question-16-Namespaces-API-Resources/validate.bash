#!/bin/bash
# Validation script for Question 16 - Namespaces and API Resources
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
echo " Validating Question 16: Namespaces and API Resources"
echo "======================================"

check "/course/16/resources.txt exists" test -s /course/16/resources.txt
check "resources.txt lists exactly the namespaced API resources" \
  bash -c 'diff <(kubectl api-resources --namespaced -o name | sort) <(awk "{print \$1}" /course/16/resources.txt | sed "/^$/d" | sort)'
check "/course/16/crowded-namespace.txt names project-miami" \
  grep -q "project-miami" /course/16/crowded-namespace.txt
check "crowded-namespace.txt contains the amount 300" \
  grep -qw "300" /course/16/crowded-namespace.txt

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
