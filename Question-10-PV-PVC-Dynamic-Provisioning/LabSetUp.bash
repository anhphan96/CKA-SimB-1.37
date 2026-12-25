#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
if ! grep -q local-path-provisioner <<< "$(kubectl get deploy -A -o jsonpath='{.items[*].spec.template.spec.containers[*].image}')"; then
  echo "Installing Local Path Provisioner..."
  kubectl apply -f https://raw.githubusercontent.com/rancher/local-path-provisioner/v0.0.31/deploy/local-path-storage.yaml
fi
kubectl create ns project-bern --dry-run=client -o yaml | kubectl apply -f -
mkdir -p /course/10
cat > /course/10/backup.yaml <<'EOF'
apiVersion: batch/v1
kind: Job
metadata:
  name: backup
  namespace: project-bern
spec:
  backoffLimit: 0
  template:
    spec:
      volumes:
        - name: backup
          emptyDir: {}
      containers:
        - name: bash
          image: bash:5
          command:
            - bash
            - -c
            - |
              set -x
              touch /backup/backup-$(date +%Y-%m-%d-%H-%M-%S).tar.gz
              sleep 15
          volumeMounts:
            - name: backup
              mountPath: /backup
      restartPolicy: Never
EOF
kubectl get sc
echo "[OK] Question 10 lab setup complete."
