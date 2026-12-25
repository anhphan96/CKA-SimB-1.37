#!/bin/bash
# Cleanup script for Question 13 - Multi Containers and Pod shared Volume
set -uo pipefail
echo "Cleaning up Question 13: Multi Containers and Pod shared Volume..."

kubectl delete pod multi-container-playground --ignore-not-found --force --grace-period=0 2>/dev/null
rm -f ~/13.yaml

echo "[OK] Question 13 cleanup complete"
