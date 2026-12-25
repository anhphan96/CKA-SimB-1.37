#!/bin/bash
# Cleanup script for Question 16 - Namespaces and API Resources
set -uo pipefail
echo "Cleaning up Question 16: Namespaces and API Resources..."

kubectl delete ns project-jinan project-miami project-melbourne project-seoul project-toronto --ignore-not-found --wait=false
rm -rf /course/16

echo "[OK] Question 16 cleanup complete"
