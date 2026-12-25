#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
mkdir -p /course/7
rm -f /course/7/etcd-version /course/7/etcd-snapshot.db
CP=$(kubectl get nodes -l node-role.kubernetes.io/control-plane -o jsonpath='{.items[0].metadata.name}')
# the etcd mirror pod can be briefly missing right after a kubelet restart: wait for it
for _ in $(seq 1 60); do kubectl -n kube-system get pod "etcd-$CP" >/dev/null 2>&1 && break; sleep 2; done
kubectl -n kube-system wait --for=condition=Ready "pod/etcd-$CP" --timeout=120s >/dev/null 2>&1 || true
VER=$(sed -n 's/.*image:.*etcd:\([0-9][0-9.]*\).*/\1/p' /etc/kubernetes/manifests/etcd.yaml | sed -n 1p)
[ -n "$VER" ] || VER=$(kubectl -n kube-system exec "etcd-$CP" -- etcd --version | awk '/etcd Version/{print $3}')
echo "etcd in cluster: v$VER"
if ! command -v etcdctl >/dev/null || ! command -v etcdutl >/dev/null; then
  echo "Installing etcdctl/etcdutl v$VER..."
  T=$(mktemp -d)
  curl -fsSL "https://github.com/etcd-io/etcd/releases/download/v${VER}/etcd-v${VER}-linux-amd64.tar.gz" | tar xz -C "$T"
  install -m 0755 "$T/etcd-v${VER}-linux-amd64/etcdctl" "$T/etcd-v${VER}-linux-amd64/etcdutl" /usr/local/bin/
  rm -rf "$T"
fi
etcdctl version | sed -n 1p
echo "[OK] Question 7 lab setup complete."
