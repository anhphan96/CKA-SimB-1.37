#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
kubectl get nodes -o json | python3 -c 'import sys,json; [print(n["metadata"]["name"], ",".join(sorted(n["metadata"]["labels"]))) for n in json.load(sys.stdin)["items"]]' > "$STATE_DIR/q12-node-labels"
kubectl get nodes -o custom-columns=NAME:.metadata.name,TAINTS:.spec.taints[*].key
echo "[OK] Question 12 lab setup complete."
