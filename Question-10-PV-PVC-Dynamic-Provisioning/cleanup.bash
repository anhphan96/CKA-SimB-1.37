#!/bin/bash
# Cleanup script for Question 10 - PV PVC Dynamic Provisioning
set -uo pipefail
echo "Cleaning up Question 10: PV PVC Dynamic Provisioning..."

PVS=$(kubectl get pv -o jsonpath='{range .items[?(@.spec.storageClassName=="local-backup")]}{.metadata.name}{" "}{end}')
kubectl delete ns project-bern --ignore-not-found --wait=true --timeout=120s
for PV in $PVS; do kubectl delete pv "$PV" --ignore-not-found; done
kubectl delete sc local-backup --ignore-not-found
rm -rf /course/10 ~/sc.yaml

echo "[OK] Question 10 cleanup complete"
