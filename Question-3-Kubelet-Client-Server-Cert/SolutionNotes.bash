ssh node01
find /var/lib/kubelet/pki
openssl x509 -noout -text -in /var/lib/kubelet/pki/kubelet-client-current.pem | grep Issuer
openssl x509 -noout -text -in /var/lib/kubelet/pki/kubelet-client-current.pem | grep "Extended Key Usage" -A1
openssl x509 -noout -text -in /var/lib/kubelet/pki/kubelet.crt | grep Issuer
openssl x509 -noout -text -in /var/lib/kubelet/pki/kubelet.crt | grep "Extended Key Usage" -A1
exit

# /course/3/certificate-info.txt (on the controlplane), e.g.:
cat > /course/3/certificate-info.txt <<'EOF'
Issuer: CN = kubernetes
X509v3 Extended Key Usage: TLS Web Client Authentication
Issuer: CN = node01-ca@1730211854
X509v3 Extended Key Usage: TLS Web Server Authentication
EOF
