#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
D=/course/17/operator
rm -rf "$D"; mkdir -p "$D/base" "$D/prod"

cat > $D/base/kustomization.yaml <<'EOF'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
- crds.yaml
- rbac.yaml
- operator.yaml
- classes.yaml
- students.yaml
transformers:
- |-
  apiVersion: builtin
  kind: NamespaceTransformer
  metadata:
    name: notImportantHere
    namespace: NAMESPACE_REPLACE
  unsetOnly: false
  setRoleBindingSubjects: allServiceAccounts
EOF

cat > $D/base/crds.yaml <<'EOF'
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata:
  name: classes.education.killer.sh
spec:
  group: education.killer.sh
  names:
    kind: Class
    plural: classes
    singular: class
  scope: Namespaced
  versions:
  - name: v1
    served: true
    storage: true
    schema:
      openAPIV3Schema:
        type: object
        properties:
          spec:
            type: object
            properties:
              name: {type: string}
              description: {type: string}
---
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata:
  name: students.education.killer.sh
spec:
  group: education.killer.sh
  names:
    kind: Student
    plural: students
    singular: student
  scope: Namespaced
  versions:
  - name: v1
    served: true
    storage: true
    schema:
      openAPIV3Schema:
        type: object
        properties:
          spec:
            type: object
            properties:
              name: {type: string}
              description: {type: string}
EOF

cat > $D/base/rbac.yaml <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: operator-role
  namespace: default
rules:
- apiGroups:
  - education.killer.sh
  resources:
  - classes
  verbs:
  - get
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: operator-rolebinding
  namespace: default
subjects:
  - kind: ServiceAccount
    name: operator
    namespace: default
roleRef:
  kind: Role
  name: operator-role
  apiGroup: rbac.authorization.k8s.io
EOF

KUBECTL=$(command -v kubectl)
cat > $D/base/operator.yaml <<EOF
apiVersion: v1
kind: ServiceAccount
metadata:
  name: operator
  namespace: default
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: operator
  namespace: default
  labels:
    app: operator
spec:
  replicas: 1
  selector:
    matchLabels:
      app: operator
  template:
    metadata:
      labels:
        app: operator
    spec:
      serviceAccountName: operator
      volumes:
      - name: kubectl
        hostPath:
          path: ${KUBECTL}
          type: File
      containers:
      - name: operator
        image: busybox:1
        volumeMounts:
        - name: kubectl
          mountPath: /usr/local/bin/kubectl
          readOnly: true
        command: ["/bin/sh", "-c"]
        args:
          - |
            set -x
            while true; do
              kubectl get students
              kubectl get classes
              sleep 10
            done
EOF

cat > $D/base/classes.yaml <<'EOF'
apiVersion: education.killer.sh/v1
kind: Class
metadata:
  name: advanced
spec:
  name: Advanced Kubernetes
  description: Deep dive into operators, CRDs and RBAC
EOF

cat > $D/base/students.yaml <<'EOF'
apiVersion: education.killer.sh/v1
kind: Student
metadata:
  name: student1
spec:
  name: Alice Johnson
  description: A student focusing on cluster networking
---
apiVersion: education.killer.sh/v1
kind: Student
metadata:
  name: student2
spec:
  name: Bob Smith
  description: A student interested in storage and stateful workloads
---
apiVersion: education.killer.sh/v1
kind: Student
metadata:
  name: student3
spec:
  name: Carol Williams
  description: A student excelling in container orchestration and management
EOF

cat > $D/prod/kustomization.yaml <<'EOF'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
- ../base
patches:
- path: operator.yaml
transformers:
- |-
  apiVersion: builtin
  kind: NamespaceTransformer
  metadata:
    name: notImportantHere
    namespace: operator-prod
  unsetOnly: false
  setRoleBindingSubjects: allServiceAccounts
EOF

cat > $D/prod/operator.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: operator
  labels:
    project_id: prod_7768e94e-88da-4744-9135-f1e7fbb96daf
EOF

kubectl create ns operator-prod --dry-run=client -o yaml | kubectl apply -f - >/dev/null
# CRDs first, then the rest (custom resources need the CRDs to be established)
kubectl kustomize $D/prod | kubectl apply -f - >/dev/null 2>&1 || true
kubectl wait crd classes.education.killer.sh students.education.killer.sh --for=condition=Established --timeout=60s
kubectl kustomize $D/prod | kubectl apply -f -
kubectl -n operator-prod rollout status deploy operator --timeout=120s
echo "[OK] Question 17 lab setup complete."
