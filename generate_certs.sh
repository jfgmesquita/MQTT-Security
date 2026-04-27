#!/usr/bin/env bash
# PKI for MQTT with mTLS
# Generates Root CA, server certificate (Mosquitto) & client certificates

set -e

CERTS_DIR="./certs"
CA_DIR="$CERTS_DIR/ca"
SERVER_DIR="$CERTS_DIR/server"
DEVICE_DIR="$CERTS_DIR/clients/device"

# CA parameters
CA_SUBJ="/C=PT/ST=Porto/L=Porto/O=UPT/OU=CA/CN=iot-ca"
SRV_SUBJ="/C=PT/ST=Porto/L=Porto/O=UPT/OU=Broker/CN=mosquitto-secure"
DEV_SUBJ="/C=PT/ST=Porto/L=Porto/O=UPT/OU=Devices/CN=mock-device"

# Clean Start
rm -rf "$CERTS_DIR"/*
mkdir -p -m 755 "$CA_DIR" "$SERVER_DIR" "$DEVICE_DIR"

echo "[1/4] Generating Root CA..."
# Generates the CA private key
openssl genrsa -out "$CA_DIR/ca.key" 4096 # 4096 bits -> more secure for a root CA

# Creates the self-signed CA certificate
# -x509: generates a certificate directly (not a CSR)
openssl req -new -x509 \
    -days 90 \
    -key "$CA_DIR/ca.key" \
    -out "$CA_DIR/ca.crt" \
    -subj "$CA_SUBJ" \
    -addext "basicConstraints=critical,CA:TRUE" \
    -addext "keyUsage=critical,keyCertSign,cRLSign"


echo ""
echo "[2/4] Generating Server Certificate (Mosquitto)..."
# Server private key
openssl genrsa -out "$SERVER_DIR/server.key" 2048

# Create a temporary config file for SAN
cat <<EOF > "$SERVER_DIR/server_ext.cnf"
subjectAltName = DNS:mosquitto-secure,DNS:localhost,IP:127.0.0.1
EOF

# CSR -> Certificate Signing Request (request for signature from CA)
openssl req -new \
    -key "$SERVER_DIR/server.key" \
    -out "$SERVER_DIR/server.csr" \
    -subj "$SRV_SUBJ"

# The CA signs the server CSR, producing the final certificate
# -CAcreateserial: creates serial file (ca.srl) for tracking
openssl x509 -req \
    -days 90 \
    -in "$SERVER_DIR/server.csr" \
    -CA "$CA_DIR/ca.crt" \
    -CAkey "$CA_DIR/ca.key" \
    -CAcreateserial \
    -extfile "$SERVER_DIR/server_ext.cnf" \
    -out "$SERVER_DIR/server.crt"

rm "$SERVER_DIR/server_ext.cnf"


echo ""
echo "[3/4] Generating Client Certificate: mock-device..."
# Client private key
openssl genrsa -out "$DEVICE_DIR/device.key" 2048

# CSR -> Certificate Signing Request (request for signature from CA)
openssl req -new \
    -key "$DEVICE_DIR/device.key" \
    -out "$DEVICE_DIR/device.csr" \
    -subj "$DEV_SUBJ"

# The CA signs the server CSR, producing the final certificate
openssl x509 -req \
    -days 90 \
    -in "$DEVICE_DIR/device.csr" \
    -CA "$CA_DIR/ca.crt" \
    -CAkey "$CA_DIR/ca.key" \
    -CAserial "$CA_DIR/ca.srl" \
    -out "$DEVICE_DIR/device.crt"


echo ""
echo "[4/4] Applying Permission Hardening..."

# Private keys: only owner reads (rw-------)
chmod 600 "$CA_DIR/ca.key"
chmod 600 "$SERVER_DIR/server.key"
chmod 600 "$DEVICE_DIR/device.key"

# Change ownership so each container can read its own private key
sudo chown 1883:1883 "$SERVER_DIR/server.key" # Mosquitto Broker UID 1883)
sudo chown 1000:1000 "$DEVICE_DIR/device.key" # Mock Device, Node.js (UID 1000)

# Public certificates: everyone can read (rw-r--r--)
chmod 644 "$CA_DIR/ca.crt"
chmod 644 "$SERVER_DIR/server.crt"
chmod 644 "$DEVICE_DIR/device.crt"

# Cleanup: CSRs are no longer needed after signing
rm -f "$SERVER_DIR/server.csr" "$DEVICE_DIR/device.csr"

echo ""
echo "PKI Generation Completed."