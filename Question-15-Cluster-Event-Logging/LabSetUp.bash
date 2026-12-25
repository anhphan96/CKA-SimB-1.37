#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
mkdir -p /course/15
rm -f /course/15/*
CP=$(kubectl get nodes -l node-role.kubernetes.io/control-plane -o jsonpath='{.items[0].metadata.name}')
if kubectl -n kube-system get ds kube-proxy >/dev/null 2>&1; then DS=kube-proxy; else DS=cilium-envoy; fi
POD=$(kubectl -n kube-system get pod -o jsonpath='{range .items[*]}{.metadata.name} {.spec.nodeName}{"\n"}{end}' | awk -v ds="$DS" -v n="$CP" '$1 ~ "^"ds"-" && $2==n {print $1}' | sed -n 1p)
echo "$DS $POD" > "$STATE_DIR/q15-target"
if [[ "$DS" != kube-proxy ]]; then
  echo "NOTE: no kube-proxy in this cluster (Killercoda: Cilium). Use the DaemonSet Pod '$DS' on $CP instead (see Questions.bash)."
fi
echo "Target Pod: kube-system/$POD"
echo "[OK] Question 15 lab setup complete."
