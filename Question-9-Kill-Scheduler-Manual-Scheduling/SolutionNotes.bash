kubectl -n kube-system get pod | grep schedule
cd /etc/kubernetes/manifests/
mv kube-scheduler.yaml ..
watch crictl ps                                   # wait until kube-scheduler is gone

kubectl run manual-schedule --image=httpd:2-alpine
kubectl get pod manual-schedule -o wide           # Pending, NODE <none>

kubectl get pod manual-schedule -o yaml > 9.yaml
vim 9.yaml                                        # spec.nodeName: controlplane
kubectl replace --force -f 9.yaml
kubectl get pod manual-schedule -o wide           # Running on controlplane

mv ../kube-scheduler.yaml .
kubectl -n kube-system get pod | grep schedule    # Running
kubectl run manual-schedule2 --image=httpd:2-alpine
kubectl get pod -o wide | grep schedule           # manual-schedule2 on node01
