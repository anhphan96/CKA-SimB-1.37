# Question 2 | Create a Static Pod and Service
#
# Create a Static Pod named my-static-pod in Namespace default on the
# controlplane node. It should be of image nginx:1-alpine and have resource
# requests for 10m CPU and 20Mi memory.
#
# Create a NodePort Service named static-pod-service which exposes that static
# Pod on port 80.
#
# Note: For verification check if the new Service has one Endpoint. It should
# also be possible to access the Pod via the internal IP address of the
# controlplane node, for example using curl <CONTROLPLANE_IP>:NODE_PORT
#
# Documentation Reference
# https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/
