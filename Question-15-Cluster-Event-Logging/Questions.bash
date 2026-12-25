# Question 15 | Cluster Event Logging
#
# 1. Write a kubectl command into /course/15/cluster_events.sh which shows the
#    latest events in the whole cluster, ordered by time
#    (metadata.creationTimestamp)
# 2. Delete the kube-proxy Pod and write the events this caused into
#    /course/15/pod_kill.log on the controlplane
# 3. Manually kill the containerd container of the kube-proxy Pod and write the
#    events into /course/15/container_kill.log
#
# Note (Killercoda): the Killercoda CKA playground runs Cilium WITHOUT kube-proxy.
# There, use the Pod of DaemonSet cilium-envoy that runs on the controlplane node
# instead of the kube-proxy Pod (LabSetUp.bash prints which one).
#
# Documentation Reference
# https://kubernetes.io/docs/reference/kubectl/quick-reference/
# https://kubernetes.io/docs/tasks/debug/debug-cluster/crictl/
