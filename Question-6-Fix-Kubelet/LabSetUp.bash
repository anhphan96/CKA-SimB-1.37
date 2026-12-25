#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
DROPIN=$(systemctl show kubelet -p DropInPaths --value | tr ' ' '\n' | grep 10-kubeadm.conf | sed -n 1p)
[[ -n "$DROPIN" && -f "$DROPIN" ]] || { echo "kubelet drop-in 10-kubeadm.conf not found" >&2; exit 1; }
echo "$DROPIN" > "$STATE_DIR/q6-dropin"
[[ -f "$STATE_DIR/q6-10-kubeadm.conf" ]] || cp "$DROPIN" "$STATE_DIR/q6-10-kubeadm.conf"
kubectl delete pod success --ignore-not-found --force --grace-period=0 2>/dev/null || true

KUBELET_BIN=$(command -v kubelet)
sed -i "s#^ExecStart=${KUBELET_BIN} #ExecStart=/usr/local/bin/kubelet #" "$DROPIN"
systemctl daemon-reload
systemctl stop kubelet
echo "[OK] Question 6 lab setup complete. The kubelet on $(hostname) is broken now."
