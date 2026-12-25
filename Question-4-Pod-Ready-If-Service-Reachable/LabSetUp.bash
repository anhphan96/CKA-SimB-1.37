#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: service-am-i-ready
  namespace: default
  labels: {id: cross-server-ready}
spec:
  selector: {id: cross-server-ready}
  ports:
  - port: 80
    targetPort: 80
EOF
echo "[OK] Question 4 lab setup complete."
