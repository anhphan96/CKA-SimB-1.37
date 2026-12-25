#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
kubectl create ns lima-workload --dry-run=client -o yaml | kubectl apply -f -
kubectl create ns lima-control --dry-run=client -o yaml | kubectl apply -f -

kubectl apply -f - <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: department
  namespace: lima-workload
spec:
  replicas: 2
  selector:
    matchLabels: {name: department}
  template:
    metadata:
      labels: {name: department}
    spec:
      containers:
      - name: pod
        image: httpd:2-alpine
---
apiVersion: v1
kind: Service
metadata:
  name: department
  namespace: lima-workload
spec:
  clusterIP: None
  selector: {name: department}
  ports:
  - port: 80
---
apiVersion: v1
kind: Service
metadata:
  name: section
  namespace: lima-workload
spec:
  selector: {name: section}
  ports:
  - port: 80
---
apiVersion: v1
kind: Pod
metadata:
  name: section100
  namespace: lima-workload
  labels: {name: section}
spec:
  hostname: section100
  subdomain: section
  containers:
  - name: pod
    image: httpd:2-alpine
---
apiVersion: v1
kind: Pod
metadata:
  name: section200
  namespace: lima-workload
  labels: {name: section}
spec:
  hostname: section200
  subdomain: section
  containers:
  - name: pod
    image: httpd:2-alpine
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: control-config
  namespace: lima-control
data:
  DNS_1: kubernetes.default.cluster.local
  DNS_2: department.lima-workload.cluster.local
  DNS_3: section100.lima-workload.svc.cluster.local
  DNS_4: 1.2.3.4.kube-system.pod.cluster.local
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: controller
  namespace: lima-control
spec:
  replicas: 2
  selector:
    matchLabels: {app: controller}
  template:
    metadata:
      labels: {app: controller}
    spec:
      containers:
      - name: controller
        image: busybox:1
        envFrom:
        - configMapRef:
            name: control-config
        command: ["sh", "-c"]
        args:
        - |
          set -x
          while true; do
            for H in "$DNS_1" "$DNS_2" "$DNS_3" "$DNS_4"; do
              nslookup "$H" || { echo "FAILED to resolve $H"; exit 1; }
            done
            touch /tmp/ready
            sleep 10
          done
        readinessProbe:
          exec:
            command: ["cat", "/tmp/ready"]
          periodSeconds: 5
EOF
kubectl -n lima-workload wait pod section100 section200 --for=condition=Ready --timeout=180s || true
echo "[OK] Question 1 lab setup complete. (Deployment lima-control/controller is failing on purpose)"
