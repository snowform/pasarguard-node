#!/bin/sh
set -e

mkdir -p "${GENERATED_CONFIG_PATH:-/var/lib/pg-node/generated}"

# ── Print startup info ─────────────────────────────────────────────────────────
echo "[entrypoint] ============================================"
echo "[entrypoint] API_KEY: $API_KEY"
echo "[entrypoint] ============================================"
echo "[entrypoint] TLS Certificate:"
echo "────────────────────────────────────────────────────"
cat "$SSL_CERT_FILE"
echo "────────────────────────────────────────────────────"

# ── Always bind to 0.0.0.0 inside container ───────────────────────────────────
export NODE_HOST=0.0.0.0

echo "[entrypoint] Starting PasarGuard Node on 0.0.0.0:${SERVICE_PORT}..."
exec ./main
