#!/bin/bash
# Validation script for Question 10 - PV PVC Dynamic Provisioning
set -uo pipefail

PASS=0
FAIL=0
TOTAL=0

check() {
  local description="$1"
  shift
  TOTAL=$((TOTAL + 1))
  if "$@" >/dev/null 2>&1; then
    echo "  PASS: $description"
    PASS=$((PASS + 1))
  else
    echo "  FAIL: $description"
    FAIL=$((FAIL + 1))
  fi
}

# squeeze whitespace (openssl pads single-digit days with two spaces)
norm() { tr -s '[:space:]' ' ' | sed 's/^ //; s/ $//'; }
export -f norm

echo "======================================"
echo " Validating Question 10: PV PVC Dynamic Provisioning"
echo "======================================"

sc() { kubectl get sc local-backup -o jsonpath="$1"; }
export -f sc
check "StorageClass local-backup uses provisioner rancher.io/local-path" bash -c '[[ "$(sc "{.provisioner}")" == "rancher.io/local-path" ]]'
check "StorageClass local-backup has reclaimPolicy Retain" bash -c '[[ "$(sc "{.reclaimPolicy}")" == "Retain" ]]'
check "StorageClass local-backup has volumeBindingMode WaitForFirstConsumer" bash -c '[[ "$(sc "{.volumeBindingMode}")" == "WaitForFirstConsumer" ]]'
check "/course/10/backup.yaml defines a PVC (50Mi, storageClassName local-backup)" \
  bash -c 'grep -q "kind: PersistentVolumeClaim" /course/10/backup.yaml && grep -qE "storage:\s*50Mi" /course/10/backup.yaml && grep -qE "storageClassName:\s*local-backup" /course/10/backup.yaml'
check "/course/10/backup.yaml Job uses persistentVolumeClaim instead of emptyDir" \
  bash -c 'grep -q "persistentVolumeClaim" /course/10/backup.yaml && ! grep -q "emptyDir" /course/10/backup.yaml'
check "Job backup completed (succeeded=1, waits up to 90s)" \
  timeout --foreground $((FAIL ? 3 : 90)) bash -c 'until [[ "$(kubectl -n project-bern get job backup -o jsonpath="{.status.succeeded}")" == "1" ]]; do sleep 3; done'
check "Job backup mounts a PVC" \
  bash -c '[[ -n "$(kubectl -n project-bern get job backup -o jsonpath="{.spec.template.spec.volumes[*].persistentVolumeClaim.claimName}")" ]]'
check "PVC used by the Job is Bound, 50Mi, StorageClass local-backup" \
  bash -c 'C=$(kubectl -n project-bern get job backup -o jsonpath="{.spec.template.spec.volumes[*].persistentVolumeClaim.claimName}"); [[ "$(kubectl -n project-bern get pvc $C -o jsonpath="{.status.phase} {.spec.resources.requests.storage} {.spec.storageClassName}")" == "Bound 50Mi local-backup" ]]'
check "PV was created dynamically by rancher.io/local-path (Retain)" \
  bash -c 'C=$(kubectl -n project-bern get job backup -o jsonpath="{.spec.template.spec.volumes[*].persistentVolumeClaim.claimName}"); PV=$(kubectl -n project-bern get pvc $C -o jsonpath="{.spec.volumeName}"); [[ "$(kubectl get pv $PV -o jsonpath="{.metadata.annotations.pv\.kubernetes\.io/provisioned-by} {.spec.persistentVolumeReclaimPolicy}")" == "rancher.io/local-path Retain" ]]'

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
