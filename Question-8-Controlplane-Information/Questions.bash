# Question 8 | Get Controlplane Information
#
# Check how the controlplane components kubelet, kube-apiserver, kube-scheduler,
# kube-controller-manager and etcd are started/installed on the controlplane node.
#
# Also find out the name of the DNS application and how it's started/installed in
# the cluster.
#
# Write your findings into file /course/8/controlplane-components.txt. The file
# should be structured like:
#
#   kubelet: [TYPE]
#   kube-apiserver: [TYPE]
#   kube-scheduler: [TYPE]
#   kube-controller-manager: [TYPE]
#   etcd: [TYPE]
#   dns: [TYPE] [NAME]
#
# Choices of [TYPE] are: not-installed, process, static-pod, pod
#
# Documentation Reference
# https://kubernetes.io/docs/concepts/overview/components/
