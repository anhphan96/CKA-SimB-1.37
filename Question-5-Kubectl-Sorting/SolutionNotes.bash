echo 'kubectl get pod -A --sort-by=.metadata.creationTimestamp' > /course/5/find_pods.sh
echo 'kubectl get pod -A --sort-by=.metadata.uid' > /course/5/find_pods_uid.sh
sh /course/5/find_pods.sh
sh /course/5/find_pods_uid.sh
