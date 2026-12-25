#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
kubectl delete pod multi-container-playground --ignore-not-found --force --grace-period=0 2>/dev/null || true
echo "[OK] Question 13 lab setup complete."
