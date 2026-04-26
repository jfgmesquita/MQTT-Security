#!/usr/bin/env bash
# Attack 02 - Network Sniffing
# Attacker captures traffic on port 8883 and tries to read it.

LOG=logs/attack_02.log
PCAP=logs/attack_02.pcap
mkdir -p logs
exec > >(tee "$LOG") 2>&1

echo "Attack 02: Network Sniffing"
date
echo
echo "Attacker captures traffic on port 8883 with tcpdump."
echo "A legitimate client publishes a secret payload during the capture."
echo

# Start capture in background
sudo tcpdump -i any -w "$PCAP" 'port 8883' 2>/dev/null &
sleep 2

# Legitimate publish - the "secret" payload to capture
echo "Publishing: SECRET_PASSWORD_42"
mosquitto_pub -h localhost -p 8883 \
    --cafile certs/ca/ca.crt \
    --cert  certs/clients/device/device.crt \
    --key   certs/clients/device/device.key \
    -u mock-device -P mock-device123 \
    -t "DataTopic/MQ_DEVICE/randnum" \
    -m "SECRET_PASSWORD_42"

sleep 2
sudo pkill -f "tcpdump.*port 8883" 2>/dev/null
sleep 1
echo

echo "Capture saved: $PCAP"
echo
echo "Searching for 'SECRET_PASSWORD_42' in the capture:"
if sudo tcpdump -r "$PCAP" -A 2>/dev/null | grep -q "SECRET_PASSWORD_42"; then
    echo "FOUND - traffic was readable"
else
    echo "NOT FOUND - payload is encrypted, attacker sees nothing"
fi
