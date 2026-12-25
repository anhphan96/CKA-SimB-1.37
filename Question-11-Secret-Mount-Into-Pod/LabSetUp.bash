#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
mkdir -p /course/11
cat > /course/11/secret1.yaml <<EOF
apiVersion: v1
data:
  halt: $(printf '#! /bin/sh\n### BEGIN INIT INFO\n# Provides:          halt\n# Short-Description: Execute the halt command.\n### END INIT INFO\nhalt\n' | base64 -w0)
kind: Secret
metadata:
  creationTimestamp: null
  name: secret1
  namespace: todo
EOF
echo "[OK] Question 11 lab setup complete. File: /course/11/secret1.yaml"
