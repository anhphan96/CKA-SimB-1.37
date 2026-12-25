cd /course/17/operator
kubectl kustomize base
kubectl kustomize prod
kubectl -n operator-prod logs deploy/operator     # Forbidden: cannot list students / classes

kubectl -n operator-prod create role operator-role --verb list --resource student --resource class -o yaml --dry-run=client
vim base/rbac.yaml
#   rules:
#   - apiGroups:
#     - education.killer.sh
#     resources:
#     - students
#     - classes
#     verbs:
#     - list

vim base/students.yaml
#   ---
#   apiVersion: education.killer.sh/v1
#   kind: Student
#   metadata:
#     name: student4
#   spec:
#     name: Some Name
#     description: Some Description

kubectl kustomize /course/17/operator/prod | kubectl apply -f -
kubectl -n operator-prod get student
kubectl -n operator-prod logs deploy/operator --tail=10
