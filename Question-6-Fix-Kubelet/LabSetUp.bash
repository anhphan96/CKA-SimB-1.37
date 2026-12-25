#!/bin/bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root (Killercoda default) on the controlplane node" >&2; exit 1; }
STATE_DIR=/root/.cka-sima
mkdir -p "$STATE_DIR"
KUBELET_BIN=$(command -v kubelet)
# the unit file that starts the kubelet: usually the kubeadm drop-in 10-kubeadm.conf, else any drop-in / the unit
DROPIN=""
for F in $(systemctl show kubelet -p DropInPaths --value) $(systemctl show kubelet -p FragmentPath --value); do
  [[ -f "$F" ]] && grep -qE "^ExecStart=${KUBELET_BIN}( |$)" "$F" && { DROPIN=$F; break; }
done
[[ -n "$DROPIN" ]] || { echo "no kubelet unit file with ExecStart=${KUBELET_BIN} found" >&2; exit 1; }
echo "$DROPIN" > "$STATE_DIR/q6-dropin"
[[ -f "$STATE_DIR/q6-10-kubeadm.conf" ]] || cp "$DROPIN" "$STATE_DIR/q6-10-kubeadm.conf"
kubectl delete pod success --ignore-not-found --force --grace-period=0 2>/dev/null || true

# point ExecStart to a kubelet binary that does not exist
BROKEN=/usr/local/bin/kubelet
[[ "$KUBELET_BIN" == "$BROKEN" || -e "$BROKEN" ]] && BROKEN=/usr/local/sbin/kubelet
sed -i -E "s#^ExecStart=${KUBELET_BIN}( |$)#ExecStart=${BROKEN}\1#" "$DROPIN"
echo "kubelet unit file: $DROPIN"
systemctl daemon-reload
systemctl stop kubelet
echo "[OK] Question 6 lab setup complete. The kubelet on $(hostname) is broken now."
