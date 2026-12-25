cd /etc/kubernetes/manifests/
kubectl run my-static-pod --image=nginx:1-alpine -o yaml --dry-run=client > my-static-pod.yaml
vim my-static-pod.yaml
#   resources:
#     requests:
#       cpu: 10m
#       memory: 20Mi
kubectl get pod -A | grep my-static            # my-static-pod-controlplane

kubectl expose pod my-static-pod-controlplane --name static-pod-service --type=NodePort --port 80
kubectl get svc,endpointslice -l run=my-static-pod
IP=$(kubectl get node controlplane -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')
NP=$(kubectl get svc static-pod-service -o jsonpath='{.spec.ports[0].nodePort}')
curl "$IP:$NP"
