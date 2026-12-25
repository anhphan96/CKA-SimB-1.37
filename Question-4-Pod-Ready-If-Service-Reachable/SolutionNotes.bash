kubectl run ready-if-service-ready --image=nginx:1-alpine --dry-run=client -o yaml > 4_pod1.yaml
# add to the container:
#   livenessProbe:
#     exec:
#       command:
#       - 'true'
#   readinessProbe:
#     exec:
#       command:
#       - sh
#       - -c
#       - 'wget -T2 -O- http://service-am-i-ready:80'
vim 4_pod1.yaml
kubectl create -f 4_pod1.yaml
kubectl get pod ready-if-service-ready          # 0/1
kubectl describe pod ready-if-service-ready | grep -i readiness

kubectl run am-i-ready --image=nginx:1-alpine --labels="id=cross-server-ready"
kubectl describe svc service-am-i-ready         # Endpoints: <am-i-ready IP>:80
kubectl get pod ready-if-service-ready          # 1/1 after a few seconds
