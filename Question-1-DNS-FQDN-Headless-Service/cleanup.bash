#!/bin/bash
# Cleanup script for Question 1 - DNS / FQDN / Headless Service
set -uo pipefail
echo "Cleaning up Question 1: DNS / FQDN / Headless Service..."

kubectl delete ns lima-control lima-workload --ignore-not-found

echo "[OK] Question 1 cleanup complete"
