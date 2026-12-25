# Question 9 | Kill Scheduler, Manual Scheduling
#
# 1. Temporarily stop the kube-scheduler in a way that lets you start it again
#    afterwards.
# 2. Create a single Pod named manual-schedule of image httpd:2-alpine, confirm
#    it's created but not scheduled on any node.
# 3. Now you're the scheduler and have all its power, manually schedule that Pod
#    on the controlplane node. Make sure it's running.
# 4. Start the kube-scheduler again and confirm it's running correctly by creating
#    a second Pod named manual-schedule2 of image httpd:2-alpine and check if it's
#    running on node01.
#
# Documentation Reference
# https://kubernetes.io/docs/concepts/scheduling-eviction/kube-scheduler/
# https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/#nodename
