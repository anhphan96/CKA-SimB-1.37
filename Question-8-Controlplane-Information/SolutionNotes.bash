ps aux | grep kubelet
systemctl status kubelet                 # systemd service -> process
find /usr/lib/systemd | grep -E 'kube|etcd'
ls /etc/kubernetes/manifests/            # apiserver, scheduler, controller-manager, etcd -> static-pod
kubectl -n kube-system get pod -o wide
kubectl -n kube-system get deploy,ds     # coredns Deployment -> pod

cat > /course/8/controlplane-components.txt <<'EOF'
kubelet: process
kube-apiserver: static-pod
kube-scheduler: static-pod
kube-controller-manager: static-pod
etcd: static-pod
dns: pod coredns
EOF
