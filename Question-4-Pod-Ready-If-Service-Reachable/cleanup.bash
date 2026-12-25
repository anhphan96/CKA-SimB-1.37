#!/bin/bash
# Cleanup script for Question 4 - Pod Ready if Service is reachable
set -uo pipefail
echo "Cleaning up Question 4: Pod Ready if Service is reachable..."

kubectl delete pod ready-if-service-ready am-i-ready --ignore-not-found --force --grace-period=0 2>/dev/null
kubectl delete svc service-am-i-ready --ignore-not-found
rm -f ~/4_pod1.yaml

echo "[OK] Question 4 cleanup complete"
