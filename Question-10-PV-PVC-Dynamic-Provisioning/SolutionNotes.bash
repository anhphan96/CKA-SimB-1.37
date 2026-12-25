kubectl get sc
cat > sc.yaml <<'EOF'
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: local-backup
provisioner: rancher.io/local-path
reclaimPolicy: Retain
volumeBindingMode: WaitForFirstConsumer
EOF
kubectl apply -f sc.yaml

cd /course/10 && cp backup.yaml backup.yaml_ori
vim backup.yaml
# add on top:
#   apiVersion: v1
#   kind: PersistentVolumeClaim
#   metadata:
#     name: backup-pvc
#     namespace: project-bern
#   spec:
#     accessModes: [ReadWriteOnce]
#     resources:
#       requests:
#         storage: 50Mi
#     storageClassName: local-backup
#   ---
# and replace the emptyDir volume:
#   volumes:
#     - name: backup
#       persistentVolumeClaim:
#         claimName: backup-pvc

kubectl delete -f backup.yaml --ignore-not-found     # if the old Job ran already
kubectl apply -f backup.yaml
kubectl -n project-bern get job,pod,pvc
kubectl get pv
