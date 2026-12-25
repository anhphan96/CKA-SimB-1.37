kubectl get node
kubectl describe node controlplane | grep Taint -A1
kubectl get node controlplane --show-labels

kubectl run pod1 --image=httpd:2-alpine --dry-run=client -o yaml > 12.yaml
vim 12.yaml
#   containers[0].name: pod1-container
#   tolerations:
#   - effect: NoSchedule
#     key: node-role.kubernetes.io/control-plane
#   nodeSelector:
#     node-role.kubernetes.io/control-plane: ""
kubectl create -f 12.yaml
kubectl get pod pod1 -o wide          # NODE controlplane
