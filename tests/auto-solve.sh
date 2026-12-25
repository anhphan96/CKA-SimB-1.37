#!/bin/bash
# Automated reference solutions (non-interactive) used to self-test the labs
Q=$1
CP=$(kubectl get nodes -l node-role.kubernetes.io/control-plane -o jsonpath='{.items[0].metadata.name}')
WORKER=$(kubectl get nodes -l '!node-role.kubernetes.io/control-plane' -o jsonpath='{.items[0].metadata.name}')
SSH="ssh -o StrictHostKeyChecking=no"
case $Q in
1) kubectl -n lima-control patch cm control-config --type merge -p '{"data":{
     "DNS_1":"kubernetes.default.svc.cluster.local",
     "DNS_2":"department.lima-workload.svc.cluster.local",
     "DNS_3":"section100.section.lima-workload.svc.cluster.local",
     "DNS_4":"1-2-3-4.kube-system.pod.cluster.local"}}'
   kubectl -n lima-control rollout restart deploy controller
   kubectl -n lima-control rollout status deploy controller --timeout=120s ;;
2) cat > /etc/kubernetes/manifests/my-static-pod.yaml <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  labels:
    run: my-static-pod
  name: my-static-pod
spec:
  containers:
  - image: nginx:1-alpine
    name: my-static-pod
    resources:
      requests:
        cpu: 10m
        memory: 20Mi
EOF
   timeout 120 bash -c "until kubectl get pod my-static-pod-$CP >/dev/null 2>&1; do sleep 3; done"
   kubectl wait pod my-static-pod-$CP --for=condition=Ready --timeout=120s
   kubectl expose pod my-static-pod-$CP --name static-pod-service --type=NodePort --port 80
   sleep 5 ;;
3) C=$($SSH $WORKER 'F=/var/lib/kubelet/pki/kubelet-client-current.pem; openssl x509 -noout -text -in $F | grep "Issuer:" | sed "s/^ *//"; echo "X509v3 Extended Key Usage: $(openssl x509 -noout -text -in $F | grep -A1 "Extended Key Usage" | tail -1 | sed "s/^ *//")"')
   S=$($SSH $WORKER 'F=/var/lib/kubelet/pki/kubelet.crt; [ -e /var/lib/kubelet/pki/kubelet-server-current.pem ] && F=/var/lib/kubelet/pki/kubelet-server-current.pem; openssl x509 -noout -text -in $F | grep "Issuer:" | sed "s/^ *//"; echo "X509v3 Extended Key Usage: $(openssl x509 -noout -text -in $F | grep -A1 "Extended Key Usage" | tail -1 | sed "s/^ *//")"')
   printf '%s\n%s\n' "$C" "$S" > /course/3/certificate-info.txt
   cat /course/3/certificate-info.txt ;;
4) kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  labels:
    run: ready-if-service-ready
  name: ready-if-service-ready
spec:
  containers:
  - image: nginx:1-alpine
    name: ready-if-service-ready
    livenessProbe:
      exec:
        command: ['true']
    readinessProbe:
      exec:
        command: [sh, -c, 'wget -T2 -O- http://service-am-i-ready:80']
EOF
   sleep 20
   kubectl get pod ready-if-service-ready
   kubectl run am-i-ready --image=nginx:1-alpine --labels="id=cross-server-ready"
   kubectl wait pod ready-if-service-ready --for=condition=Ready --timeout=90s ;;
5) echo 'kubectl get pod -A --sort-by=.metadata.creationTimestamp' > /course/5/find_pods.sh
   echo 'kubectl get pod -A --sort-by=.metadata.uid' > /course/5/find_pods_uid.sh ;;
6) DROPIN=$(cat /root/.cka-sima/q6-dropin)
   sed -i -E "s#^ExecStart=/usr/local/s?bin/kubelet( |$)#ExecStart=$(command -v kubelet)\1#" "$DROPIN"
   systemctl daemon-reload
   systemctl restart kubelet
   kubectl wait node $CP --for=condition=Ready --timeout=120s
   kubectl run success --image nginx:1-alpine
   kubectl wait pod success --for=condition=Ready --timeout=90s ;;
7) kubectl -n kube-system exec etcd-$CP -- etcd --version > /course/7/etcd-version
   etcdctl snapshot save /course/7/etcd-snapshot.db \
     --cacert /etc/kubernetes/pki/etcd/ca.crt \
     --cert /etc/kubernetes/pki/etcd/server.crt \
     --key /etc/kubernetes/pki/etcd/server.key ;;
8) cat > /course/8/controlplane-components.txt <<'EOF'
kubelet: process
kube-apiserver: static-pod
kube-scheduler: static-pod
kube-controller-manager: static-pod
etcd: static-pod
dns: pod coredns
EOF
   ;;
9) mv /etc/kubernetes/manifests/kube-scheduler.yaml /etc/kubernetes/
   timeout 120 bash -c "while crictl ps --name kube-scheduler -q | grep -q .; do sleep 3; done"
   sleep 5
   kubectl run manual-schedule --image=httpd:2-alpine
   sleep 5
   kubectl get pod manual-schedule -o wide
   kubectl get pod manual-schedule -o yaml | sed "s/^spec:/spec:\n  nodeName: $CP/" > /root/9.yaml
   kubectl replace --force -f /root/9.yaml
   kubectl wait pod manual-schedule --for=condition=Ready --timeout=90s
   mv /etc/kubernetes/kube-scheduler.yaml /etc/kubernetes/manifests/
   timeout 120 bash -c "until [[ \$(kubectl -n kube-system get pod kube-scheduler-$CP -o jsonpath='{.status.phase}' 2>/dev/null) == Running ]]; do sleep 3; done"
   sleep 10
   kubectl run manual-schedule2 --image=httpd:2-alpine
   kubectl wait pod manual-schedule2 --for=condition=Ready --timeout=90s ;;
10) kubectl apply -f - <<'EOF'
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: local-backup
provisioner: rancher.io/local-path
reclaimPolicy: Retain
volumeBindingMode: WaitForFirstConsumer
EOF
    python3 - <<'EOF'
f='/course/10/backup.yaml'
s=open(f).read()
pvc='''apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: backup-pvc
  namespace: project-bern
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 50Mi
  storageClassName: local-backup
---
'''
s=s.replace("          emptyDir: {}", "          persistentVolumeClaim:\n            claimName: backup-pvc")
open(f,'w').write(pvc+s)
EOF
    kubectl apply -f /course/10/backup.yaml
    kubectl -n project-bern wait job backup --for=condition=Complete --timeout=120s ;;
11) kubectl create ns secret
    sed 's/namespace: .*/namespace: secret/' /course/11/secret1.yaml | kubectl create -f -
    kubectl -n secret create secret generic secret2 --from-literal=user=user1 --from-literal=pass=1234
    kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: secret-pod
  namespace: secret
spec:
  containers:
  - name: secret-pod
    image: busybox:1
    command: [sh, -c, sleep 1d]
    env:
    - name: APP_USER
      valueFrom: {secretKeyRef: {name: secret2, key: user}}
    - name: APP_PASS
      valueFrom: {secretKeyRef: {name: secret2, key: pass}}
    volumeMounts:
    - name: secret1
      mountPath: /tmp/secret1
      readOnly: true
  volumes:
  - name: secret1
    secret:
      secretName: secret1
EOF
    kubectl -n secret wait pod secret-pod --for=condition=Ready --timeout=90s ;;
12) kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: pod1
spec:
  containers:
  - image: httpd:2-alpine
    name: pod1-container
  tolerations:
  - effect: NoSchedule
    key: node-role.kubernetes.io/control-plane
  nodeSelector:
    node-role.kubernetes.io/control-plane: ""
EOF
    kubectl wait pod pod1 --for=condition=Ready --timeout=90s ;;
13) kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: multi-container-playground
spec:
  containers:
  - image: nginx:1-alpine
    name: c1
    env:
    - name: MY_NODE_NAME
      valueFrom: {fieldRef: {fieldPath: spec.nodeName}}
    volumeMounts: [{name: vol, mountPath: /vol}]
  - image: busybox:1
    name: c2
    command: ["sh", "-c", "while true; do date >> /vol/date.log; sleep 1; done"]
    volumeMounts: [{name: vol, mountPath: /vol}]
  - image: busybox:1
    name: c3
    command: ["sh", "-c", "tail -f /vol/date.log"]
    volumeMounts: [{name: vol, mountPath: /vol}]
  volumes:
  - name: vol
    emptyDir: {}
EOF
    kubectl wait pod multi-container-playground --for=condition=Ready --timeout=90s; sleep 5 ;;
14) CONF=$(ls /etc/cni/net.d/ | grep -E '\.conf(list)?$' | sort | head -1)
    NAME=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["name"])' /etc/cni/net.d/$CONF)
    cat > /course/14/cluster-info <<EOF
1: $(kubectl get nodes -l node-role.kubernetes.io/control-plane --no-headers | wc -l)
2: $(kubectl get nodes -l '!node-role.kubernetes.io/control-plane' --no-headers | wc -l)
3: $(grep -oP '(?<=--service-cluster-ip-range=)\S+' /etc/kubernetes/manifests/kube-apiserver.yaml)
4: $NAME, /etc/cni/net.d/$CONF
5: -$CP
EOF
    cat /course/14/cluster-info ;;
15) echo 'kubectl get events -A --sort-by=.metadata.creationTimestamp' > /course/15/cluster_events.sh
    read -r DS OLD < /root/.cka-sima/q15-target
    kubectl -n kube-system delete pod "$OLD"
    sleep 15
    sh /course/15/cluster_events.sh | grep -E "$DS" | tail -15 > /course/15/pod_kill.log
    NEW=$(kubectl -n kube-system get pod -o jsonpath='{range .items[*]}{.metadata.name} {.spec.nodeName}{"\n"}{end}' | awk -v ds="$DS" -v n="$CP" '$1 ~ "^"ds"-" && $2==n {print $1}' | head -1)
    kubectl -n kube-system wait pod "$NEW" --for=condition=Ready --timeout=120s
    CID=$(crictl ps --name "$DS" -q | head -1)
    crictl rm --force "$CID"
    sleep 20
    sh /course/15/cluster_events.sh | grep -E "$NEW" | tail -6 > /course/15/container_kill.log
    cat /course/15/pod_kill.log /course/15/container_kill.log ;;
16) kubectl api-resources --namespaced -o name > /course/16/resources.txt
    echo "project-miami with 300 roles" > /course/16/crowded-namespace.txt ;;
17) D=/course/17/operator
    python3 - <<'EOF'
f='/course/17/operator/base/rbac.yaml'
s=open(f).read()
s=s.replace("""  resources:
  - classes
  verbs:
  - get""","""  resources:
  - students
  - classes
  verbs:
  - list""")
open(f,'w').write(s)
EOF
    cat >> $D/base/students.yaml <<'EOF'
---
apiVersion: education.killer.sh/v1
kind: Student
metadata:
  name: student4
spec:
  name: Some Name
  description: Some Description
EOF
    kubectl kustomize $D/prod | kubectl apply -f -
    sleep 20 ;;
esac
