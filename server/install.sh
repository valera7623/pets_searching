#!/bin/bash
set -euo pipefail

mkdir -p /home/valera/pet-search
tar -xzf /tmp/pet-search-server.tgz -C /home/valera/pet-search
cd /home/valera/pet-search

if [ ! -f .env ]; then
  secret=$(python3 -c 'import secrets; print(secrets.token_urlsafe(48))')
  printf 'JWT_SECRET=%s\nPUBLIC_BASE=https://aigardener.com.ru/pets\nDATA_DIR=/data\n' "$secret" > .env
  chmod 600 .env
fi
# Подтянуть ключи Yandex из ИИ-садовника, если ещё не заданы.
if ! grep -q '^YANDEX_API_KEY=' .env 2>/dev/null; then
  for candidate in \
    /home/valera/ai-gardener/server/deploy/recognize.env \
    /etc/ai-gardener/recognize.env \
    /home/username/ai-gardener/server/deploy/recognize.env
  do
    if [ -f "$candidate" ]; then
      # shellcheck disable=SC1090
      set -a
      # shellcheck source=/dev/null
      . "$candidate"
      set +a
      if [ -n "${YANDEX_API_KEY:-}" ]; then
        {
          echo "YANDEX_API_KEY=${YANDEX_API_KEY}"
          echo "YANDEX_FOLDER_ID=${YANDEX_FOLDER_ID:-}"
          echo "YANDEX_MODEL=${YANDEX_MODEL:-deepseek-v4.1-flash}"
        } >> .env
        echo "yandex keys imported from $candidate"
        break
      fi
    fi
  done
fi

if docker compose version >/dev/null 2>&1; then
  docker compose up -d --build
else
  docker-compose up -d --build
fi

ready=0
for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
  if curl -fsS http://127.0.0.1:8094/health >/tmp/pets-health.txt; then
    ready=1
    break
  fi
  sleep 2
done
echo "local_health=$ready $(cat /tmp/pets-health.txt 2>/dev/null || true)"
if [ "$ready" != 1 ]; then
  docker ps --format '{{.Names}} {{.Status}} {{.Ports}}' | grep pet || true
  docker logs --tail 80 pet-search-api-1 || true
  exit 1
fi

caddy=/home/valera/gameforge/Caddyfile
cp "$caddy" "$caddy.bak-pets"
python3 - << 'PY'
from pathlib import Path
path = Path("/home/valera/gameforge/Caddyfile")
text = path.read_text()
block = "\thandle_path /pets/* {\n\t\treverse_proxy 172.19.0.1:8094\n\t}\n"
start = text.find("\naigardener.com.ru {")
end = text.find("\nhttp://aigardener.com.ru {", start)
if start < 0 or end < 0:
    raise SystemExit("aigardener site not found")
section = text[start:end]
if "handle_path /pets/" in section or "handle /pets/" in section:
    print("caddy already routes /pets")
else:
    marker = '\trespond "ИИ-садовник: используйте /v1/recognize" 404\n'
    if marker not in section:
        raise SystemExit("Caddyfile marker not found")
    section = section.replace(marker, block + marker, 1)
    path.write_text(text[:start] + section + text[end:])
    print("caddy route added")
PY

if ! docker exec gameforge-caddy-1 caddy reload --config /etc/caddy/Caddyfile; then
  cp "$caddy.bak-pets" "$caddy"
  docker exec gameforge-caddy-1 caddy reload --config /etc/caddy/Caddyfile
  echo "caddy reload failed, restored previous file"
  exit 1
fi

echo "public_pets $(curl -fsS -o /tmp/pets-public.txt -w '%{http_code}' https://aigardener.com.ru/pets/health) $(cat /tmp/pets-public.txt)"
echo "gardener_health $(curl -sS -o /dev/null -w '%{http_code}' https://aigardener.com.ru/health)"
echo "gardener_root $(curl -sS -o /dev/null -w '%{http_code}' https://aigardener.com.ru/)"

reg_code=$(curl -sS -o /tmp/pets-reg.json -w '%{http_code}' \
  -X POST https://aigardener.com.ru/pets/auth/register \
  -H 'content-type: application/json' \
  -d '{"name":"Проверка","email":"pets-check@example.com","password":"secret1"}')
python3 - << 'PY'
import json
from pathlib import Path
raw = Path("/tmp/pets-reg.json").read_text()
try:
    data = json.loads(raw)
except json.JSONDecodeError:
    data = {"raw": raw[:180]}
print("register_ok", isinstance(data, dict) and "token" in data and data.get("user", {}).get("email") == "pets-check@example.com")
if "token" not in data:
    print("register_body", {k: data[k] for k in data if k != "token"} if isinstance(data, dict) else data)
PY
echo "register_http $reg_code"
rm -f /tmp/pets-reg.json /tmp/pets-health.txt /tmp/pets-public.txt
