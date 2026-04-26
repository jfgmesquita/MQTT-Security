#!/usr/bin/env bash
# Attack 03 - Invalid Certificate
# Attacker creates a fake CA, signs his own cert and tries to use it.

LOG=logs/attack_03.log
FAKE=logs/fake_certs
mkdir -p "$FAKE"
exec > >(tee "$LOG") 2>&1

echo "Attack 03: Publish with Invalid Certificate"
date
echo
echo "Attacker creates his own CA and signs a fake client certificate."
echo

# Step 1: attacker creates his own CA
openssl genrsa -out "$FAKE/fake-ca.key" 2048 2>/dev/null
openssl req -new -x509 -days 90 \
    -key "$FAKE/fake-ca.key" \
    -out "$FAKE/fake-ca.crt" \
    -subj "/CN=fake-ca" 2>/dev/null

# Step 2: attacker generates a client cert and signs it with his fake CA
openssl genrsa -out "$FAKE/attacker.key" 2048 2>/dev/null
openssl req -new \
    -key "$FAKE/attacker.key" \
    -out "$FAKE/attacker.csr" \
    -subj "/CN=mock-device" 2>/dev/null
openssl x509 -req -days 90 \
    -in "$FAKE/attacker.csr" \
    -CA "$FAKE/fake-ca.crt" \
    -CAkey "$FAKE/fake-ca.key" \
    -CAcreateserial \
    -out "$FAKE/attacker.crt" 2>/dev/null

echo "Fake certificate generated. Trying to publish with it..."
echo

mosquitto_pub -h localhost -p 8883 \
    --cafile certs/ca/ca.crt \
    --cert  "$FAKE/attacker.crt" \
    --key   "$FAKE/attacker.key" \
    -t "DataTopic/MQ_DEVICE/randnum" \
    -m "evil from fake cert"

echo
echo "Broker log:"
docker logs mosquitto-secure --since 10s 2>&1 | tail -3
rm -rf "$FAKE"
