echo 'kubectl get events -A --sort-by=.metadata.creationTimestamp' > /course/15/cluster_events.sh
sh /course/15/cluster_events.sh

# Pod of the DaemonSet on the controlplane (kube-proxy, or cilium-envoy on Killercoda)
kubectl -n kube-system get pod -o wide | grep -E 'kube-proxy|cilium-envoy'
POD=cilium-envoy-xxxxx                                  # the one on the controlplane
kubectl -n kube-system delete pod "$POD"
sh /course/15/cluster_events.sh | tail -20
sh /course/15/cluster_events.sh | grep -E 'cilium-envoy|kube-proxy' | tail > /course/15/pod_kill.log

crictl ps | grep -E 'kube-proxy|cilium-envoy'
crictl rm --force "$(crictl ps --name cilium-envoy -q | sed -n 1p)"
crictl ps | grep -E 'kube-proxy|cilium-envoy'          # new container
sh /course/15/cluster_events.sh | tail -5 > /course/15/container_kill.log
