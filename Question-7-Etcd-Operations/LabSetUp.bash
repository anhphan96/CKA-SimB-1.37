#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
mkdir -p /course/7
rm -f /course/7/etcd-version /course/7/etcd-snapshot.db
CP=$(kubectl get nodes -l node-role.kubernetes.io/control-plane -o jsonpath='{.items[0].metadata.name}')
VER=$(kubectl -n kube-system exec "etcd-$CP" -- etcd --version | awk '/etcd Version/{print $3}')
echo "etcd in cluster: v$VER"
if ! command -v etcdctl >/dev/null || ! command -v etcdutl >/dev/null; then
  echo "Installing etcdctl/etcdutl v$VER..."
  T=$(mktemp -d)
  curl -fsSL "https://github.com/etcd-io/etcd/releases/download/v${VER}/etcd-v${VER}-linux-amd64.tar.gz" | tar xz -C "$T"
  install -m 0755 "$T/etcd-v${VER}-linux-amd64/etcdctl" "$T/etcd-v${VER}-linux-amd64/etcdutl" /usr/local/bin/
  rm -rf "$T"
fi
etcdctl version | head -1
echo "[OK] Question 7 lab setup complete."
