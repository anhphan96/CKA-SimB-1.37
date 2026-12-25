#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
[[ -f /etc/kubernetes/manifests/kube-scheduler.yaml ]] && cp /etc/kubernetes/manifests/kube-scheduler.yaml "$STATE_DIR/q9-kube-scheduler.yaml"
kubectl delete pod manual-schedule manual-schedule2 --ignore-not-found --force --grace-period=0 2>/dev/null || true
kubectl -n kube-system get pod -l component=kube-scheduler
echo "[OK] Question 9 lab setup complete."
