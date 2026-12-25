#!/bin/bash
# Cleanup script for Question 17 - Operator, CRDs, RBAC, Kustomize
set -uo pipefail
echo "Cleaning up Question 17: Operator, CRDs, RBAC, Kustomize..."

kubectl delete ns operator-prod --ignore-not-found
kubectl delete crd classes.education.killer.sh students.education.killer.sh --ignore-not-found
rm -rf /course/17

echo "[OK] Question 17 cleanup complete"
