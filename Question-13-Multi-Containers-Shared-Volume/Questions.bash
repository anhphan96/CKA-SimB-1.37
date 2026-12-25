# Question 13 | Multi Containers and Pod shared Volume
#
# Create a Pod with multiple containers named multi-container-playground in
# Namespace default:
#
# 1. It should have a volume attached and mounted into each container. The volume
#    shouldn't be persisted or shared with other Pods
# 2. Container c1 with image nginx:1-alpine should have the name of the node where
#    its Pod is running, available as environment variable MY_NODE_NAME
# 3. Container c2 with image busybox:1 should write the output of the date command
#    every second in the shared volume into file date.log. You can use
#    while true; do date >> /your/vol/path/date.log; sleep 1; done for this.
# 4. Container c3 with image busybox:1 should constantly write the content of file
#    date.log from the shared volume to stdout. You can use
#    tail -f /your/vol/path/date.log for this.
#
# Note: Check the logs of container c3 to confirm correct setup
#
# Documentation Reference
# https://kubernetes.io/docs/tasks/access-application-cluster/communicate-containers-same-pod-shared-volume/
# https://kubernetes.io/docs/tasks/inject-data-application/environment-variable-expose-pod-information/
