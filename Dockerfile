# Staging image: game assets and player saves are mounted at runtime.
FROM node:22-alpine

ENV NODE_ENV=production \
    PORT=8080 \
    HOST=0.0.0.0 \
    NINJASAGA_DATA_DIR=/data \
    NINJASAGA_WEB_ROOT=/app/web

WORKDIR /app

# The Node server uses only built-in modules.
COPY server/ ./server/

RUN mkdir -p /data /app/web \
    && chown -R node:node /app /data

USER node
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:8080/healthz').then(r => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"

CMD ["node", "server/index.js"]
