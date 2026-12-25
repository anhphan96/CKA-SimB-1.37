#!/bin/bash
# Validation script for Question 17 - Operator, CRDs, RBAC, Kustomize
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
echo " Validating Question 17: Operator, CRDs, RBAC, Kustomize"
echo "======================================"

D=/course/17/operator
SA=system:serviceaccount:operator-prod:operator
export D SA
check "SA operator can list students in operator-prod" \
  bash -c '[[ "$(kubectl -n operator-prod auth can-i list students.education.killer.sh --as $SA)" == "yes" ]]'
check "SA operator can list classes in operator-prod" \
  bash -c '[[ "$(kubectl -n operator-prod auth can-i list classes.education.killer.sh --as $SA)" == "yes" ]]'
check "Change was made in the base config (base/rbac.yaml lists students and classes)" \
  bash -c 'grep -q students $D/base/rbac.yaml && grep -q classes $D/base/rbac.yaml && grep -qE "^\s*-\s*list" $D/base/rbac.yaml'
check "Student student4 is defined in the base config" \
  bash -c 'kubectl kustomize $D/base | grep -qE "name:\s*student4"'
check "Student student4 exists in operator-prod" \
  kubectl -n operator-prod get student student4
check "student4 has spec.name and spec.description" \
  bash -c '[[ -n "$(kubectl -n operator-prod get student student4 -o jsonpath="{.spec.name}")" && -n "$(kubectl -n operator-prod get student student4 -o jsonpath="{.spec.description}")" ]]'
check "Students student1-3 and Class advanced still exist" \
  bash -c 'kubectl -n operator-prod get student student1 student2 student3 && kubectl -n operator-prod get class advanced'
check "Operator logs are free of Forbidden errors (waits up to 30s)" \
  timeout --foreground $((FAIL ? 3 : 30)) bash -c 'until ! kubectl -n operator-prod logs deploy/operator --tail=6 | grep -q Forbidden; do sleep 5; done'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
