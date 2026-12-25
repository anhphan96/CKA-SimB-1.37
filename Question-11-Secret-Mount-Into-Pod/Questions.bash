# Question 11 | Create Secret and mount into Pod
#
# Create Namespace secret and implement the following in it:
#
# 1. Create Pod secret-pod with image busybox:1. It should be kept running by
#    executing sleep 1d or something similar
# 2. Create the existing Secret /course/11/secret1.yaml and mount it read-only
#    into the Pod at /tmp/secret1
# 3. Create a new Secret called secret2 which should contain user=user1 and
#    pass=1234. These entries should be available inside the Pod's container as
#    environment variables APP_USER and APP_PASS
#
# Documentation Reference
# https://kubernetes.io/docs/concepts/configuration/secret/
# https://kubernetes.io/docs/tasks/inject-data-application/distribute-credentials-secure/
