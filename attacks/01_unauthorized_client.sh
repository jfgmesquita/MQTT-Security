#!/usr/bin/env bash
# Attack 01 - Unauthorized Client
# Attacker tries to publish without a client certificate.

LOG=logs/attack_01.log
mkdir -p logs
exec > >(tee "$LOG") 2>&1

echo "Attack 01: Unauthorized Client"
date
echo
echo "Attacker tries to publish without a client certificate."
echo

mosquitto_pub -h localhost -p 8883 \
    --cafile certs/ca/ca.crt \
    -t "DataTopic/MQ_DEVICE/randnum" \
    -m "malicious payload"

echo
echo "Broker log:"
docker logs mosquitto-secure --since 10s 2>&1 | tail -3
