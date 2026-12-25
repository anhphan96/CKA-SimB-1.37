#!/bin/bash
# Cleanup script for Question 15 - Cluster Event Logging
set -uo pipefail
echo "Cleaning up Question 15: Cluster Event Logging..."

rm -rf /course/15 /root/.cka-sima/q15-target

echo "[OK] Question 15 cleanup complete"
