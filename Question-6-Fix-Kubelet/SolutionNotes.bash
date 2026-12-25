kubectl get node                     # controlplane NotReady (after ~40s)
ps aux | grep kubelet                # not running
systemctl status kubelet             # status=203/EXEC
journalctl -u kubelet --no-pager | tail
systemctl cat kubelet | grep -E "^# /|ExecStart"   # which file sets ExecStart
cat /usr/lib/systemd/system/kubelet.service.d/10-kubeadm.conf | grep ExecStart
/usr/local/bin/kubelet               # No such file or directory
whereis kubelet                      # /usr/bin/kubelet

vim /usr/lib/systemd/system/kubelet.service.d/10-kubeadm.conf
#   ExecStart=/usr/bin/kubelet $KUBELET_KUBECONFIG_ARGS ...
systemctl daemon-reload
systemctl restart kubelet
systemctl status kubelet             # active (running)
kubectl get node                     # Ready

kubectl run success --image nginx:1-alpine
kubectl get pod success -o wide
