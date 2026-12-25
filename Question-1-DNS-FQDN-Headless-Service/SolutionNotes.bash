kubectl -n lima-control get pod
kubectl -n lima-control logs deploy/controller          # FAILED to resolve ...
kubectl -n lima-workload get svc,endpointslice,pod -o wide

# test from a Pod (busybox)
kubectl run tmp --image=busybox:1 --rm -it --restart=Never -- sh
  nslookup kubernetes.default.svc.cluster.local
  nslookup department.lima-workload.svc.cluster.local          # headless -> Pod IPs
  nslookup section100.section.lima-workload.svc.cluster.local  # hostname.subdomain
  nslookup 1-2-3-4.kube-system.pod.cluster.local
  exit

kubectl -n lima-control edit cm control-config
#  DNS_1: kubernetes.default.svc.cluster.local
#  DNS_2: department.lima-workload.svc.cluster.local
#  DNS_3: section100.section.lima-workload.svc.cluster.local
#  DNS_4: 1-2-3-4.kube-system.pod.cluster.local

kubectl -n lima-control rollout restart deploy controller
kubectl -n lima-control rollout status deploy controller
kubectl -n lima-control logs deploy/controller
