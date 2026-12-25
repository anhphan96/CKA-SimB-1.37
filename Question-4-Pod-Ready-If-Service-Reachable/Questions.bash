# Question 4 | Pod Ready if Service is reachable
#
# Do the following in Namespace default:
#
# 1. Create a Pod named ready-if-service-ready of image nginx:1-alpine
# 2. Configure a LivenessProbe which simply executes command true
# 3. Configure a ReadinessProbe which checks if the url
#    http://service-am-i-ready:80 is reachable. You can use
#    wget -T2 -O- http://service-am-i-ready:80 for this
# 4. Start the Pod and confirm it isn't ready because of the ReadinessProbe.
#
# Then:
#
# 5. Create a second Pod named am-i-ready of image nginx:1-alpine with label
#    id: cross-server-ready
# 6. The already existing Service service-am-i-ready should now have that second
#    Pod as endpoint
# 7. Now the first Pod should be in ready state, check that
#
# Documentation Reference
# https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/
