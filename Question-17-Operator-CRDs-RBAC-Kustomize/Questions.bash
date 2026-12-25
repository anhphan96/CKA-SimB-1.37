# Question 17 | Operator, CRDs, RBAC, Kustomize
#
# There is Kustomize config available at /course/17/operator. It installs an
# operator which works with different CRDs. It has been deployed like this:
#
#   kubectl kustomize /course/17/operator/prod | kubectl apply -f -
#
# Perform the following changes in the Kustomize base config:
#
# 1. The operator needs to list certain CRDs. Check the logs to find out which ones
#    and adjust the permissions for Role operator-role
# 2. Add a new Student resource called student4 with any name and description
# 3. Deploy your Kustomize config changes to prod.
#
# Documentation Reference
# https://kubernetes.io/docs/reference/access-authn-authz/rbac/
# https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/
# https://kubernetes.io/docs/concepts/extend-kubernetes/api-extension/custom-resources/
