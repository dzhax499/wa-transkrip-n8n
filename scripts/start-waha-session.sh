#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${SCRIPT_DIR}/../.env"

WAHA_API_KEY="ganti-api-key-waha-kamu"
WAHA_PORT="3000"

if [[ -f "$ENV_FILE" ]]; then
  while IFS='=' read -r key value; do
    key="$(echo "$key" | tr -d '\r' | xargs)"
    value="$(echo "${value:-}" | tr -d '\r' | xargs)"
    [[ "$key" == "WAHA_API_KEY" && -n "$value" ]] && WAHA_API_KEY="$value"
    [[ "$key" == "WAHA_PORT" && -n "$value" ]] && WAHA_PORT="$value"
  done < <(grep -E '^\s*(WAHA_API_KEY|WAHA_PORT)\s*=' "$ENV_FILE" || true)
fi

BASE_URL="http://127.0.0.1:${WAHA_PORT}"
PAYLOAD='{
  "name": "default",
  "start": true,
  "config": {
    "noweb": {
      "store": {
        "enabled": true,
        "fullSync": false
      }
    },
    "webhooks": [
      {
        "url": "http://n8n:5678/webhook/wa-transkrip",
        "events": ["message.any"]
      }
    ]
  }
}'

echo "Menghubungi WAHA di ${BASE_URL} ..."
HTTP_CODE="$(curl -sS -o /tmp/waha_res.json -w "%{http_code}" \
  -X POST "${BASE_URL}/api/sessions" \
  -H "X-Api-Key: ${WAHA_API_KEY}" \
  -H "Content-Type: application/json" \
  -d "${PAYLOAD}")"

if [[ "$HTTP_CODE" -ge 200 && "$HTTP_CODE" -lt 300 ]]; then
  echo "Session 'default' berhasil dibuat & dijalankan!"
  cat /tmp/waha_res.json
  echo ""
else
  echo "Session mungkin sudah ada (HTTP ${HTTP_CODE}) — memperbarui konfigurasi & start ulang..."
  curl -fsS -X PUT "${BASE_URL}/api/sessions/default" \
    -H "X-Api-Key: ${WAHA_API_KEY}" \
    -H "Content-Type: application/json" \
    -d "${PAYLOAD}" >/dev/null
  curl -fsS -X POST "${BASE_URL}/api/sessions/default/start" \
    -H "X-Api-Key: ${WAHA_API_KEY}" >/dev/null
  echo "Session 'default' berhasil diperbarui & dijalankan!"
fi
