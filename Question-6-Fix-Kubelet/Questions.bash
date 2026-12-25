# Question 6 | Fix Kubelet
#
# There seems to be an issue with the kubelet on the controlplane node. It's not
# running.
#
# 1. Fix the kubelet and confirm that the node is available in Ready state.
# 2. Create a Pod called success in default Namespace of image nginx:1-alpine.
#
# Note (Killercoda): the controlplane is tainted here, so Pod success will be
# scheduled on node01. In the simulator the controlplane has no taints.
#
# Documentation Reference
# https://kubernetes.io/docs/tasks/debug/debug-cluster/
# https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/kubelet-integration/
