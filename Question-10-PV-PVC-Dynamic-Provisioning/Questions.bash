# Question 10 | PV PVC Dynamic Provisioning
#
# There is a backup Job which needs to be adjusted to use a PVC to store backups.
#
# 1. Create a StorageClass named local-backup which uses
#    provisioner: rancher.io/local-path and volumeBindingMode: WaitForFirstConsumer.
#    To prevent possible data loss the StorageClass should keep a PV retained even
#    if a bound PVC is deleted.
# 2. Adjust the Job at /course/10/backup.yaml to use a PVC which requests 50Mi
#    storage and uses the new StorageClass.
# 3. The PV should be created automatically by the provisioner and not manually.
# 4. Deploy your changes, verify the Job completed once and the PVC was bound to a
#    newly created PV.
#
# Note: To re-run a Job, delete it and create it again
#
# Documentation Reference
# https://kubernetes.io/docs/concepts/storage/storage-classes/
# https://kubernetes.io/docs/concepts/storage/dynamic-provisioning/
