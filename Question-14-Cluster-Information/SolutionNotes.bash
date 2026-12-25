kubectl get node                                         # roles
grep range /etc/kubernetes/manifests/kube-apiserver.yaml # --service-cluster-ip-range
find /etc/cni/net.d/                                     # e.g. 05-cilium.conflist
cat /etc/cni/net.d/05-cilium.conflist

cat > /course/14/cluster-info <<'EOF'
1: 1
2: 1
3: 10.96.0.0/12
4: Cilium, /etc/cni/net.d/05-cilium.conflist
5: -controlplane
EOF
