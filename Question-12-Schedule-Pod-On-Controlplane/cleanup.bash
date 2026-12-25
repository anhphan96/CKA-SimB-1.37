#!/bin/bash
# Cleanup script for Question 12 - Schedule Pod on Controlplane Nodes
set -uo pipefail
echo "Cleaning up Question 12: Schedule Pod on Controlplane Nodes..."

kubectl delete pod pod1 --ignore-not-found --force --grace-period=0 2>/dev/null
rm -f ~/12.yaml /root/.cka-sima/q12-node-labels

echo "[OK] Question 12 cleanup complete"
