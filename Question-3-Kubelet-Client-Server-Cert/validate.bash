#!/bin/bash
# Validation script for Question 3 - Kubelet client/server cert info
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
echo " Validating Question 3: Kubelet client/server cert info"
echo "======================================"

W=$(cat /root/.cka-sima/q3-worker 2>/dev/null || echo node01)
F=/course/3/certificate-info.txt
SSH="ssh -o StrictHostKeyChecking=no $W"
CLIENT=/var/lib/kubelet/pki/kubelet-client-current.pem
SERVER=$($SSH 'test -e /var/lib/kubelet/pki/kubelet-server-current.pem && echo /var/lib/kubelet/pki/kubelet-server-current.pem || echo /var/lib/kubelet/pki/kubelet.crt')
CI=$($SSH openssl x509 -noout -issuer -in $CLIENT | sed 's/^issuer=\s*//' | norm)
SI=$($SSH openssl x509 -noout -issuer -in $SERVER | sed 's/^issuer=\s*//' | norm)
export F CI SI

check "$F exists" test -s "$F"
check "Contains client cert Issuer ($CI)" bash -c 'grep -qF "$(tr -d " " <<< "$CI")" <(tr -d " " < "$F")'
check "Contains server cert Issuer ($SI)" bash -c 'grep -qF "$(tr -d " " <<< "$SI")" <(tr -d " " < "$F")'
check "Contains 'TLS Web Client Authentication'" grep -q "TLS Web Client Authentication" "$F"
check "Contains 'TLS Web Server Authentication'" grep -q "TLS Web Server Authentication" "$F"

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[[ $FAIL -eq 0 ]] && echo "All checks passed!" || echo "Some checks failed."
exit $FAIL
