etcd --version                                      # not installed on the host
kubectl -n kube-system get pod | grep etcd          # static Pod etcd-controlplane
kubectl -n kube-system exec etcd-controlplane -- etcd --version > /course/7/etcd-version

grep -E -- '--(cert|key|trusted-ca)-file|listen-client' /etc/kubernetes/manifests/etcd.yaml
etcdctl snapshot save /course/7/etcd-snapshot.db \
  --cacert /etc/kubernetes/pki/etcd/ca.crt \
  --cert /etc/kubernetes/pki/etcd/server.crt \
  --key /etc/kubernetes/pki/etcd/server.key
etcdutl snapshot status /course/7/etcd-snapshot.db -w table
