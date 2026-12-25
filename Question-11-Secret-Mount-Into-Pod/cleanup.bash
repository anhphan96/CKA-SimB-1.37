#!/bin/bash
# Cleanup script for Question 11 - Create Secret and mount into Pod
set -uo pipefail
echo "Cleaning up Question 11: Create Secret and mount into Pod..."

kubectl delete ns secret --ignore-not-found
rm -rf /course/11 ~/11.yaml ~/11_secret1.yaml

echo "[OK] Question 11 cleanup complete"
