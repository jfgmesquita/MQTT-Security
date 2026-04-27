FROM node:20-alpine

WORKDIR /app

COPY package.json .

RUN npm install --omit=dev

COPY mock-device.js .

USER node

CMD ["node", "mock-device.js"]
