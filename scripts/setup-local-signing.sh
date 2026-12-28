#!/usr/bin/env bash
set -euo pipefail

CERT_NAME="${CODESIGN_IDENTITY:-ClaudePolicyRadar Local Signing}"
KEYCHAIN_PATH="${HOME}/Library/Keychains/login.keychain-db"

if security find-identity -v -p codesigning "$KEYCHAIN_PATH" 2>/dev/null | grep -q "\"${CERT_NAME}\""; then
  echo "[signing] Existing valid identity found: ${CERT_NAME}"
  security find-identity -v -p codesigning "$KEYCHAIN_PATH" | grep "\"${CERT_NAME}\""
  exit 0
fi

if ! command -v openssl >/dev/null 2>&1; then
  echo "[ERROR] openssl is required to generate a local code-signing certificate." >&2
  exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cat > "${TMP_DIR}/cert.cnf" <<EOF
[ req ]
distinguished_name = req_distinguished_name
x509_extensions = codesign_ext
prompt = no

[ req_distinguished_name ]
CN = ${CERT_NAME}

[ codesign_ext ]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
subjectKeyIdentifier = hash
EOF

echo "[signing] Generating self-signed code-signing certificate: ${CERT_NAME}"
openssl req -x509 -newkey rsa:2048 -sha256 -days 3650 -nodes \
  -keyout "${TMP_DIR}/key.pem" \
  -out "${TMP_DIR}/cert.pem" \
  -config "${TMP_DIR}/cert.cnf" >/dev/null 2>&1

P12_PASS="$(openssl rand -hex 16)"
openssl pkcs12 -export \
  -inkey "${TMP_DIR}/key.pem" \
  -in "${TMP_DIR}/cert.pem" \
  -out "${TMP_DIR}/cert.p12" \
  -name "$CERT_NAME" \
  -passout "pass:${P12_PASS}" >/dev/null 2>&1

echo "[signing] Importing into login keychain (${KEYCHAIN_PATH})..."
security import "${TMP_DIR}/cert.p12" -k "$KEYCHAIN_PATH" -P "$P12_PASS" -T /usr/bin/codesign -A

echo "[signing] Marking certificate trusted for Code Signing (may prompt for macOS password)..."
security add-trusted-cert -d -r trustRoot -p codeSign -k "$KEYCHAIN_PATH" "${TMP_DIR}/cert.pem"

echo "[signing] Verifying identity:"
security find-identity -v -p codesigning "$KEYCHAIN_PATH" | grep "\"${CERT_NAME}\"" || {
  echo "[WARN] Certificate imported. If not listed as valid yet, open Keychain Access and set '${CERT_NAME}' Code Signing trust to Always Trust." >&2
}
