#!/bin/bash
# Cleanup script for Question 6 - Fix Kubelet
set -uo pipefail
echo "Cleaning up Question 6: Fix Kubelet..."

S=/root/.cka-sima
if [[ -f $S/q6-10-kubeadm.conf && -f $S/q6-dropin ]]; then
  cp $S/q6-10-kubeadm.conf "$(cat $S/q6-dropin)"
  systemctl daemon-reload
  systemctl restart kubelet
  rm -f $S/q6-10-kubeadm.conf $S/q6-dropin
fi
kubectl delete pod success --ignore-not-found --force --grace-period=0 2>/dev/null

echo "[OK] Question 6 cleanup complete"
