#!/bin/bash
# Cleanup script for Question 9 - Kill Scheduler, Manual Scheduling
set -uo pipefail
echo "Cleaning up Question 9: Kill Scheduler, Manual Scheduling..."

if [[ ! -f /etc/kubernetes/manifests/kube-scheduler.yaml ]]; then
  if [[ -f /etc/kubernetes/kube-scheduler.yaml ]]; then mv /etc/kubernetes/kube-scheduler.yaml /etc/kubernetes/manifests/
  elif [[ -f /root/.cka-sima/q9-kube-scheduler.yaml ]]; then cp /root/.cka-sima/q9-kube-scheduler.yaml /etc/kubernetes/manifests/kube-scheduler.yaml; fi
  echo "kube-scheduler manifest restored"
fi
rm -f /root/.cka-sima/q9-kube-scheduler.yaml ~/9.yaml
kubectl delete pod manual-schedule manual-schedule2 --ignore-not-found --force --grace-period=0 2>/dev/null

echo "[OK] Question 9 cleanup complete"
