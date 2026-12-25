#!/bin/bash
# Cleanup script for Question 3 - Kubelet client/server cert info
set -uo pipefail
echo "Cleaning up Question 3: Kubelet client/server cert info..."

rm -rf /course/3 /root/.cka-sima/q3-worker

echo "[OK] Question 3 cleanup complete"
