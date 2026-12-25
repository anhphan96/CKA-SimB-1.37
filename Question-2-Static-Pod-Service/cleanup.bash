#!/bin/bash
# Cleanup script for Question 2 - Create a Static Pod and Service
set -uo pipefail
echo "Cleaning up Question 2: Create a Static Pod and Service..."

grep -l "name: my-static-pod" /etc/kubernetes/manifests/*.yaml 2>/dev/null | xargs -r rm -f
rm -f ~/my-static-pod.yaml
kubectl delete svc static-pod-service --ignore-not-found

echo "[OK] Question 2 cleanup complete"
