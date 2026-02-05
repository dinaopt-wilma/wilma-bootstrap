#!/bin/bash
set -e

echo "=== Wilma Stack Bootstrap ==="
echo ""


LEXSERVICE_REPO="https://gitlab.w-hs.de/softwaretechnik/esg-reporting/lexservice.git"
AISERVICE_REPO="https://gitlab.w-hs.de/softwaretechnik/esg-reporting/ai-service.git"
BACKEND_REPO="https://gitlab.w-hs.de/softwaretechnik/esg-reporting/wilma-backend.git"
FRONTEND_REPO="https://gitlab.w-hs.de/softwaretechnik/esg-reporting/wilma"

# User inputs
read -p "Enter your domain name (e.g., example.com): " DOMAIN
KEYCLOAK_BASE_URL="http://keycloak.$DOMAIN"

echo ""
echo "--- AI Service Configuration ---"
read -p "Provider type [openai/ollama]: " PROVIDER_TYPE
PROVIDER_TYPE=${PROVIDER_TYPE:-openai}

if [ "$PROVIDER_TYPE" = "openai" ]; then
    read -p "OpenAI API key: " PROVIDER_API_KEY
fi

read -p "Provider base URL (optional, press enter to skip): " PROVIDER_BASE_URL
read -p "Model [gpt-3.5-turbo]: " PROVIDER_MODEL
PROVIDER_MODEL=${PROVIDER_MODEL:-gpt-3.5-turbo}

# Create working directory
mkdir -p wilma-stack
cd wilma-stack

# Clone repositories
echo ""
echo "=== Cloning repositories ==="
[ -d "lexservice" ] || git clone "$LEXSERVICE_REPO" lexservice
[ -d "ai-service" ] || git clone "$AISERVICE_REPO" ai-service
[ -d "backend" ] || git clone "$BACKEND_REPO" backend
[ -d "frontend" ] || git clone "$FRONTEND_REPO" frontend

# Create Docker network
echo ""
echo "=== Creating Docker network ==="
docker network create wilma-network || true

# Deploy RabbitMQ
echo ""
echo "=== Deploying RabbitMQ ==="
docker run -d \
    --name wilma-rabbitmq \
    --network wilma-network \
    -p 5672:5672 \
    -p 15672:15672 \
    rabbitmq:3-management

# Build and deploy lexservice
echo ""
echo "=== Building and deploying lexservice ==="
cd lexservice
docker build -t lexservice -f docker/Dockerfile .
docker run -d \
    --name wilma-lexservice \
    --network wilma-network \
    --restart unless-stopped \
    lexservice
cd ..

# Build and deploy AI-Service
echo ""
echo "=== Building and deploying AI-Service ==="
cd ai-service
docker build -t ai-service .
docker run -d \
    --name wilma-ai-service \
    --network wilma-network \
    -e PROVIDER_TYPE="$PROVIDER_TYPE" \
    -e PROVIDER_API_KEY="$PROVIDER_API_KEY" \
    -e PROVIDER_BASE_URL="$PROVIDER_BASE_URL" \
    -e PROVIDER_MODEL="$PROVIDER_MODEL" \
    ai-service
cd ..

# Create realm config
cat <<EOF > wilma-realm.json
{
  "realm": "wilma",
  "enabled": true,
  "clients": [
    {
      "clientId": "wilma-frontend",
      "name": "Wilma Frontend",
      "enabled": true,
      "publicClient": true,
      "redirectUris": [
        "http://$DOMAIN/*"
      ],
      "webOrigins": [
        "+"
      ]
    }
  ]
}
EOF

# Deploy Keycloak
echo ""
echo "=== Deploying Keycloak ==="
docker run -d \
    --name wilma-keycloak \
    --network wilma-network \
    -p 8080:8080 \
    -e KEYCLOAK_ADMIN=admin \
    -e KEYCLOAK_ADMIN_PASSWORD=admin \
    -v "$(pwd)/wilma-realm.json:/opt/keycloak/data/import/wilma-realm.json" \
    quay.io/keycloak/keycloak:latest \
    start-dev --import-realm

# Setup and deploy Backend
echo ""
echo "=== Setting up Backend ==="
cd backend

# Create temporary venv and install requirements
echo "Installing Python dependencies..."
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

export DB_URL="postgresql://postgres:postgres@localhost:5432"

# Run setup
make setup

KEYCLOAK_BACKEND_BASE_URL="$KEYCLOAK_BASE_URL"

if [[ "$DOMAIN" == "localhost" ]]; then
    KEYCLOAK_BACKEND_BASE_URL="http://wilma-keycloak:8080"
fi

# Build and deploy
docker build -t backend .
docker run -d \
    --name wilma-backend \
    --network wilma-network \
    -p 8000:8000 \
    -e MULTIUSER=false \
    -e KEYCLOAK_BASE_URL="$KEYCLOAK_BACKEND_BASE_URL" \
    backend

# Cleanup venv
deactivate
cd ..

# Build and deploy Frontend
echo ""
echo "=== Building and deploying Frontend ==="
cd frontend
docker build -t frontend .
docker run -d \
    --name wilma-frontend \
    --network wilma-network \
    -e KEYCLOAK_URL="$KEYCLOAK_BASE_URL/" \
    frontend
cd ..

# Create Nginx config
echo ""
echo "=== Configuring Nginx ==="
cat > nginx.conf <<EOF
events {
    worker_connections 1024;
}

http {
    server {
        listen 80;
        server_name keycloak.$DOMAIN;

        location / {
            proxy_pass http://wilma-keycloak:8080;
            proxy_set_header Host \$host;
            proxy_set_header X-Real-IP \$remote_addr;
            proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto \$scheme;
        }
    }

    server {
        listen 80;
        server_name $DOMAIN;

        location / {
            proxy_pass http://wilma-frontend:3000;
            proxy_set_header Host \$host;
            proxy_set_header X-Real-IP \$remote_addr;
            proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto \$scheme;
        }
    }
}
EOF

docker run -d \
    --name wilma-nginx \
    --network wilma-network \
    -p 80:80 \
    -v "$(pwd)/nginx.conf:/etc/nginx/nginx.conf:ro" \
    nginx:latest

echo ""
echo "=== Bootstrap Complete! ==="
echo ""
echo "Services deployed:"
echo "- RabbitMQ: http://localhost:15672 (guest/guest)"
echo "- Keycloak: http://keycloak.$DOMAIN (admin/admin)"
echo "- Frontend: http://$DOMAIN"
echo "- Backend: http://localhost:8000"
echo ""
echo "MANUAL STEPS REQUIRED:"
echo "1. Access Keycloak at http://keycloak.$DOMAIN with user admin and password admin"
echo "2. Create permanent admin user"
echo "3. Create users under the realm Wilma"
echo ""
