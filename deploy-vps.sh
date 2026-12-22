#!/usr/bin/env bash
set -e

DOMAIN="${1:-}"
if [ -z "$DOMAIN" ]; then
  echo "Cach dung: bash deploy-vps.sh <ten-mien-hoac-IP-VPS>"
  echo "Vi du:     bash deploy-vps.sh vimaru-news.example.com"
  exit 1
fi

echo "=== 1. Cai dat Docker va Docker Compose v2 (neu chua co) ==="
if ! command -v docker >/dev/null 2>&1; then
  sudo apt-get update -y
  sudo apt-get install -y ca-certificates curl gnupg
  curl -fsSL https://get.docker.com | sudo sh
  sudo usermod -aG docker "$USER" || true
fi

if ! docker compose version >/dev/null 2>&1; then
  sudo apt-get update -y
  sudo apt-get install -y docker-compose-plugin || sudo apt-get install -y docker-compose-v2
fi

echo "=== 2. Mo firewall UFW cho port 22, 80, 4000, 5000 ==="
if command -v ufw >/dev/null 2>&1; then
  sudo ufw allow 22/tcp || true
  sudo ufw allow 80/tcp || true
  sudo ufw allow 4000/tcp || true
  sudo ufw allow 5000/tcp || true
fi

echo "=== 3. Tao file .env cho moi truong production ==="
cat << EOF > .env
JWT_SECRET=vimaru-devops-secret-2026-change-this
ADMIN_PASSWORD=admin123
JWT_EXPIRES_IN=2h
VITE_API_BASE_URL=http://${DOMAIN}:4000/api
VITE_AUTH_BASE_URL=http://${DOMAIN}:5000/api
EOF

echo "=== 4. Build va khoi chay 3 container (port 80, 4000, 5000) ==="
sudo docker compose -f docker-compose.prod.yml up -d --build
sudo docker compose -f docker-compose.prod.yml ps

echo "=== 5. Kiem tra nhanh 3 service ==="
curl -sI "http://127.0.0.1:80" | head -n 5
curl -sS "http://127.0.0.1:4000/api/news" | head -c 200; echo ""
curl -sS -X POST "http://127.0.0.1:5000/api/auth/login" \
  -H "Content-Type: application/json" \
  -d '{"password":"admin123"}'; echo ""

echo "Hoan tat! Hay truy cap: http://${DOMAIN}"
