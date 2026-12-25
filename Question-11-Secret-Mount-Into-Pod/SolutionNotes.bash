kubectl create ns secret
cp /course/11/secret1.yaml 11_secret1.yaml
vim 11_secret1.yaml                 # metadata.namespace: secret
kubectl create -f 11_secret1.yaml
kubectl -n secret create secret generic secret2 --from-literal=user=user1 --from-literal=pass=1234

kubectl -n secret run secret-pod --image=busybox:1 --dry-run=client -o yaml -- sh -c "sleep 1d" > 11.yaml
vim 11.yaml
#   containers[0]:
#     env:
#     - name: APP_USER
#       valueFrom: {secretKeyRef: {name: secret2, key: user}}
#     - name: APP_PASS
#       valueFrom: {secretKeyRef: {name: secret2, key: pass}}
#     volumeMounts:
#     - name: secret1
#       mountPath: /tmp/secret1
#       readOnly: true
#   volumes:
#   - name: secret1
#     secret:
#       secretName: secret1
kubectl create -f 11.yaml
kubectl -n secret exec secret-pod -- env | grep APP
kubectl -n secret exec secret-pod -- cat /tmp/secret1/halt
