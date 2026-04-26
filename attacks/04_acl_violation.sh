#!/usr/bin/env bash
# Attack 04 - ACL Violation
# Compromised device tries to publish on a topic outside its ACL.

LOG=logs/attack_04.log
mkdir -p logs
exec > >(tee "$LOG") 2>&1

echo "Attack 04: ACL Violation"
date
echo
echo "Compromised mock-device tries to publish on CommandTopic"

mosquitto_pub -h localhost -p 8883 \
    --cafile certs/ca/ca.crt \
    --cert  certs/clients/device/device.crt \
    --key   certs/clients/device/device.key \
    -u mock-device -P mock-device123 \
    -t "admin/shutdown" \
    -m "forged command"

echo
echo "Broker log:"
docker logs mosquitto-secure --since 10s 2>&1 | grep -iE "denied|publish" | tail -3
