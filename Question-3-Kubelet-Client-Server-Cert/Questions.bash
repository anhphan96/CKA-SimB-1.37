# Question 3 | Kubelet client/server cert info
#
# Node node01 has been added to the cluster using kubeadm and TLS bootstrapping.
#
# Find the Issuer and Extended Key Usage values on node01 for:
#
# 1. Kubelet Client Certificate, the one used for outgoing connections to the
#    kube-apiserver
# 2. Kubelet Server Certificate, the one used for incoming connections from the
#    kube-apiserver
#
# Write the information into file /course/3/certificate-info.txt (on the controlplane).
#
# Note: You can connect to the worker node using: ssh node01
#
# Documentation Reference
# https://kubernetes.io/docs/reference/access-authn-authz/kubelet-tls-bootstrapping/
# https://kubernetes.io/docs/setup/best-practices/certificates/
