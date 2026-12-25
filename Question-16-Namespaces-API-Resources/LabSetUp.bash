#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
mkdir -p /course/16
python3 - <<'EOF' | kubectl apply -f - >/dev/null
counts = {"project-jinan": 0, "project-miami": 300, "project-melbourne": 2, "project-seoul": 10, "project-toronto": 0}
items = []
for ns, n in counts.items():
    items.append({"apiVersion": "v1", "kind": "Namespace", "metadata": {"name": ns}})
    for i in range(n):
        items.append({"apiVersion": "rbac.authorization.k8s.io/v1", "kind": "Role",
                      "metadata": {"name": f"role-{i}", "namespace": ns},
                      "rules": [{"apiGroups": [""], "resources": ["pods"], "verbs": ["get"]}]})
import json; print(json.dumps({"apiVersion": "v1", "kind": "List", "items": items}))
EOF
echo "[OK] Question 16 lab setup complete."
