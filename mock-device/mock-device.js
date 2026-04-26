const mqtt   = require('mqtt');
const fs     = require('fs');

const BROKER_URL   = process.env.BROKER_URL           || 'mqtts://mosquitto-secure:8883';
const DATA_TOPIC   = process.env.DATA_TOPIC           || 'DataTopic/MQ_DEVICE/randnum';
const DEVICE_NAME  = process.env.DEVICE_NAME          || 'MQ_DEVICE';
const INTERVAL_MS  = parseInt(process.env.INTERVAL_MS || '15000');
const MQTT_USER    = process.env.MQTT_USER            || 'mock-device';
const MQTT_PASS    = process.env.MQTT_PASS            || 'mock-device123';

const options = {
  username:   MQTT_USER,
  password:   MQTT_PASS,
  ca:         fs.readFileSync('/certs/ca/ca.crt'),
  cert:       fs.readFileSync('/certs/clients/device/device.crt'),
  key:        fs.readFileSync('/certs/clients/device/device.key'),
  rejectUnauthorized: true,
};

const client = mqtt.connect(BROKER_URL, options);

client.on('connect', () => {
  console.log(`[${new Date().toISOString()}] Connected to the broker with mTLS`);
  console.log(`[INFO] Publishing to: ${DATA_TOPIC} every ${INTERVAL_MS}ms`);

  setInterval(() => {
    const value   = parseFloat((Math.random() * 100).toFixed(2));
    const payload = JSON.stringify({
      name:    'randnum',
      cmd:     'randnum',
      randnum: value,
    });

    client.publish(DATA_TOPIC, payload, { qos: 1 }, (err) => {
      if (err) console.error(`[ERROR] Failed to publish: ${err.message}`);
      else console.log(`[${new Date().toISOString()}] Published -> ${payload}`);
    });
  }, INTERVAL_MS);
});

client.on('error',  (err) => console.error(`[MQTT ERROR] ${err.message}`));
client.on('close',  ()    => console.log('[INFO] Connection closed'));