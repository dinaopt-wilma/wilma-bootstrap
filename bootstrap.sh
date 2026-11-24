#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== Wilma Stack Bootstrap ==="
echo ""

echo "=== Checking prerequisites ==="
MISSING=0

check_cmd() {
    if command -v "$1" >/dev/null 2>&1; then
        echo "  [OK] $1"
    else
        echo "  [MISSING] $1 - $2"
        MISSING=1
    fi
}

check_cmd docker "install Docker Engine: https://docs.docker.com/engine/install/"
check_cmd git "install with: sudo apt install git"
check_cmd make "install with: sudo apt install make"
check_cmd python3 "install with: sudo apt install python3"

if command -v python3 >/dev/null 2>&1; then
    VENV_TEST="$(mktemp -d)"
    if python3 -m venv "$VENV_TEST" >/dev/null 2>&1; then
        echo "  [OK] python3-venv"
    else
        echo "  [MISSING] python3-venv (python3 -m venv fails) - install with: sudo apt install python3-venv"
        MISSING=1
    fi
    rm -rf "$VENV_TEST"
fi

if command -v docker >/dev/null 2>&1; then
    if docker info >/dev/null 2>&1; then
        echo "  [OK] docker daemon"
    else
        echo "  [MISSING] docker daemon not reachable - is Docker running, and is your user allowed to use it? (add your user to the 'docker' group or run with sudo)"
        MISSING=1
    fi
fi

if command -v crontab >/dev/null 2>&1; then
    echo "  [OK] crontab (for automatic certificate renewal)"
else
    echo "  [WARN] crontab not found - automatic certificate renewal will be skipped if you choose Let's Encrypt. Install with: sudo apt install cron"
fi

if [ "$MISSING" -ne 0 ]; then
    echo ""
    echo "Error: Missing prerequisites listed above. Please install them and re-run this script."
    exit 1
fi

echo "  All prerequisites satisfied."
echo ""

LEXSERVICE_REPO="https://github.com/dinaopt-wilma/wilma-lexservice.git"
AISERVICE_REPO="https://github.com/dinaopt-wilma/wilma-ai-service.git"
BACKEND_REPO="https://github.com/dinaopt-wilma/wilma-backend.git"
FRONTEND_REPO="https://github.com/dinaopt-wilma/wilma-frontend.git"

# Check that template files exist
if [ ! -f "$SCRIPT_DIR/templates/wilma-realm.json" ]; then
    echo "Error: Template file not found: $SCRIPT_DIR/templates/wilma-realm.json"
    echo "Please ensure all template files are in the templates/ directory"
    exit 1
fi

# User inputs
prompt_domain() {
    local _allow_localhost="$1"
    echo "NOTE: Wilma is served under TWO hostnames that must BOTH point to this server:"
    echo "  - <domain>            -> Frontend"
    echo "  - keycloak.<domain>   -> Keycloak (login)"
    echo "Enter the base domain only; the 'keycloak.' subdomain is derived automatically."
    echo ""
    while true; do
        read -p "Enter your domain name (e.g., example.com): " DOMAIN
        if [ -z "$DOMAIN" ]; then
            echo "  Domain must not be empty. Please try again."
            continue
        fi
        if [ "$_allow_localhost" != "true" ] && [ "$DOMAIN" = "localhost" ]; then
            echo "  'localhost' is not valid here: Let's Encrypt cannot issue a certificate for it."
            echo "  Choose HTTP only (option 1) for a local setup, or enter a real domain."
            continue
        fi
        break
    done
}

echo "HTTPS Configuration:"
echo "1) HTTP only (local, uses 'localhost')"
echo "2) HTTPS with your own certificates"
echo "3) HTTPS with Certbot/Let's Encrypt (automatic)"

while true; do
read -p "Choose option [1-3]: " HTTPS_OPTION

case $HTTPS_OPTION in
    1)
        PROTOCOL="http"
        USE_CERTBOT=false
        NGINX_TEMPLATE="nginx-http.conf"
        DOMAIN="localhost"
        echo ""
        echo "HTTP only selected -> using 'localhost'"
        echo "  Frontend: http://localhost   Keycloak: http://keycloak.localhost"
        ;;
    2)
        PROTOCOL="https"
        USE_CERTBOT=false
        NGINX_TEMPLATE="nginx-https.conf"
        echo ""
        # localhost allowed here (e.g. self-signed certificates for local HTTPS)
        prompt_domain true
        read -p "Path to SSL certificate file: " SSL_CERT_PATH
        read -p "Path to SSL certificate key file: " SSL_KEY_PATH

        # Validate certificate files exist
        if [ ! -f "$SSL_CERT_PATH" ]; then
            echo "Error: Certificate file not found: $SSL_CERT_PATH"
            exit 1
        fi
        if [ ! -f "$SSL_KEY_PATH" ]; then
            echo "Error: Certificate key file not found: $SSL_KEY_PATH"
            exit 1
        fi
        ;;
    3)
        PROTOCOL="https"
        USE_CERTBOT=true
        NGINX_TEMPLATE="nginx-https-certbot.conf"
        echo ""
        # localhost rejected here: Let's Encrypt needs a public, real domain
        prompt_domain false
        read -p "Enter email for Let's Encrypt notifications: " CERTBOT_EMAIL
        echo ""
        echo "IMPORTANT: Before continuing, ensure:"
        echo "  - DNS A records for BOTH $DOMAIN and keycloak.$DOMAIN point to this server's public IP"
        echo "  - Port 80 and 443 are accessible from the internet"
        echo "  - No other services are using these ports"
        echo ""
        read -p "Press Enter to continue or Ctrl+C to abort..."
        ;;
    *)
        echo "  Invalid choice: '$HTTPS_OPTION'. Please enter 1, 2 or 3."
        echo ""
        continue
        ;;
esac
break
done

KEYCLOAK_BASE_URL="${PROTOCOL}://keycloak.$DOMAIN"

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

prompt_password() {
    local _label="$1" _varname="$2" _p1 _p2
    while true; do
        read -s -p "$_label: " _p1
        echo ""
        if [ -z "$_p1" ]; then
            echo "  Password must not be empty. Please try again."
            continue
        fi
        read -s -p "$_label (confirm): " _p2
        echo ""
        if [ "$_p1" = "$_p2" ]; then
            printf -v "$_varname" '%s' "$_p1"
            break
        fi
        echo "  Passwords do not match. Please try again."
    done
}

echo ""
echo "--- Keycloak Configuration ---"
read -p "Keycloak admin username [admin]: " KC_ADMIN_USER
KC_ADMIN_USER=${KC_ADMIN_USER:-admin}
prompt_password "Keycloak admin password" KC_ADMIN_PASSWORD
read -p "Wilma realm - username for the first user: " WILMA_USER
if [ -z "$WILMA_USER" ]; then
    echo "Error: Wilma realm username must not be empty."
    exit 1
fi
prompt_password "Wilma realm - password for the first user" WILMA_PASSWORD

# Create working directory
mkdir -p wilma-stack
cd wilma-stack

# Create config directory
mkdir -p config

# Clone repositories
echo ""
echo "=== Cloning repositories ==="
[ -d "wilma-lexservice" ] || git clone "$LEXSERVICE_REPO" wilma-lexservice
[ -d "wilma-ai-service" ] || git clone "$AISERVICE_REPO" wilma-ai-service
[ -d "wilma-backend" ] || git clone "$BACKEND_REPO" wilma-backend
[ -d "wilma-frontend" ] || git clone "$FRONTEND_REPO" wilma-frontend

echo ""
echo "=== Creating Docker network ==="
docker network create wilma-network || true

echo ""
echo "=== Deploying RabbitMQ ==="
RABBITMQ_USER=wilma
RABBITMQ_PASS=wilma
RABBITMQ_URL="amqp://${RABBITMQ_USER}:${RABBITMQ_PASS}@wilma-rabbitmq:5672/"
docker run -d \
    --name wilma-rabbitmq \
    --network wilma-network \
    --restart unless-stopped \
    -p 127.0.0.1:15672:15672 \
    -e RABBITMQ_DEFAULT_USER="$RABBITMQ_USER" \
    -e RABBITMQ_DEFAULT_PASS="$RABBITMQ_PASS" \
    rabbitmq:3-management

# Build and deploy lexservice
echo ""
echo "=== Building and deploying lexservice ==="
cd wilma-lexservice
docker build -t lexservice -f docker/Dockerfile .
docker run -d \
    --name wilma-lexservice \
    --network wilma-network \
    --restart unless-stopped \
    -e RABBITMQ_URL="$RABBITMQ_URL" \
    -e RABBITMQ_QUEUE="lexservice.request" \
    lexservice
cd ..

# Build and deploy AI-Service
echo ""
echo "=== Building and deploying AI-Service ==="
cd wilma-ai-service
docker build -t ai-service .
docker run -d \
    --name wilma-ai-service \
    --network wilma-network \
    --restart unless-stopped \
    -e PROVIDER_TYPE="$PROVIDER_TYPE" \
    -e PROVIDER_API_KEY="$PROVIDER_API_KEY" \
    -e PROVIDER_BASE_URL="$PROVIDER_BASE_URL" \
    -e PROVIDER_MODEL="$PROVIDER_MODEL" \
    -e RABBITMQ_URL="$RABBITMQ_URL" \
    -e RABBITMQ_QUEUE="ai_prompts" \
    ai-service
cd ..

# Generate Keycloak realm config from template and inject the first realm user
echo ""
echo "=== Generating Keycloak realm configuration ==="
DOMAIN="$DOMAIN" PROTOCOL="$PROTOCOL" \
WILMA_USER="$WILMA_USER" WILMA_PASSWORD="$WILMA_PASSWORD" \
TEMPLATE="$SCRIPT_DIR/templates/wilma-realm.json" OUT="config/wilma-realm.json" \
python3 - <<'PY'
import json, os
tpl = open(os.environ["TEMPLATE"]).read()
tpl = tpl.replace("${DOMAIN}", os.environ["DOMAIN"]).replace("${PROTOCOL}", os.environ["PROTOCOL"])
realm = json.loads(tpl)
realm.setdefault("users", []).append({
    "username": os.environ["WILMA_USER"],
    "enabled": True,
    "credentials": [{"type": "password", "value": os.environ["WILMA_PASSWORD"], "temporary": False}],
})
with open(os.environ["OUT"], "w") as f:
    json.dump(realm, f, indent=2)
PY
chmod 644 config/wilma-realm.json

echo "Keycloak configuration generated at: config/wilma-realm.json"

# Deploy Keycloak database (dedicated, persistent via named volume)
echo ""
echo "=== Deploying Keycloak database ==="
KC_DB_PASSWORD="$(python3 -c 'import secrets; print(secrets.token_hex(16))')"
docker run -d \
    --name wilma-keycloak-db \
    --network wilma-network \
    --restart unless-stopped \
    -e POSTGRES_DB=keycloak \
    -e POSTGRES_USER=keycloak \
    -e POSTGRES_PASSWORD="$KC_DB_PASSWORD" \
    -v wilma-keycloak-db-data:/var/lib/postgresql \
    postgres

echo "Waiting for Keycloak database to become ready..."
for _ in $(seq 1 30); do
    if docker exec wilma-keycloak-db pg_isready -U keycloak >/dev/null 2>&1; then
        break
    fi
    sleep 2
done

# Deploy Keycloak (production mode; TLS terminated at nginx; realm + first user imported)
echo ""
echo "=== Deploying Keycloak ==="
docker run -d \
    --name wilma-keycloak \
    --network wilma-network \
    --restart unless-stopped \
    -e KC_DB=postgres \
    -e KC_DB_URL=jdbc:postgresql://wilma-keycloak-db/keycloak \
    -e KC_DB_USERNAME=keycloak \
    -e KC_DB_PASSWORD="$KC_DB_PASSWORD" \
    -e KC_BOOTSTRAP_ADMIN_USERNAME="$KC_ADMIN_USER" \
    -e KC_BOOTSTRAP_ADMIN_PASSWORD="$KC_ADMIN_PASSWORD" \
    -e KC_HOSTNAME="$KEYCLOAK_BASE_URL" \
    -e KC_HTTP_ENABLED=true \
    -e KC_PROXY_HEADERS=xforwarded \
    -v "$(pwd)/config/wilma-realm.json:/opt/keycloak/data/import/wilma-realm.json" \
    quay.io/keycloak/keycloak:latest \
    start --import-realm

# Setup and deploy Backend
echo ""
echo "=== Setting up Backend ==="
cd wilma-backend

# Create temporary venv and install requirements
echo "Installing Python dependencies..."
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

export DB_URL="postgresql://postgres:postgres@localhost:5432/postgres"

# Run setup (creates the wilma_db container, runs migrations + seed data)
make setup

KEYCLOAK_BACKEND_BASE_URL="$KEYCLOAK_BASE_URL"

if [[ "$DOMAIN" == "localhost" ]]; then
    KEYCLOAK_BACKEND_BASE_URL="http://wilma-keycloak:8080"
fi

# --- CONTAINER view: used by the running backend (reaches wilma_db over the network) ---
BACKEND_DB_URL="postgresql://postgres:postgres@wilma_db:5432/postgres"

# Build and deploy
docker build -t backend .
docker run -d \
    --name wilma-backend \
    --network wilma-network \
    --restart unless-stopped \
    -p 127.0.0.1:8000:8000 \
    -e MULTIUSER=false \
    -e AUTH_CHECK=true \
    -e KEYCLOAK_BASE_URL="$KEYCLOAK_BACKEND_BASE_URL" \
    -e KEYCLOAK_REALM=wilma \
    -e KEYCLOAK_CLIENT_ID=wilma-frontend \
    -e DB_URL="$BACKEND_DB_URL" \
    backend

# Cleanup venv
deactivate
cd ..

# Build and deploy Frontend
echo ""
echo "=== Building and deploying Frontend ==="
cd wilma-frontend
docker build -t frontend .
docker run -d \
    --name wilma-frontend \
    --network wilma-network \
    --restart unless-stopped \
    -e KEYCLOAK_URL="$KEYCLOAK_BASE_URL/" \
    -e KEYCLOAK_REALM="wilma" \
    -e KEYCLOAK_CLIENT_ID="wilma-frontend" \
    -e ENABLE_AUTH="1" \
    -e API_URL="http://wilma-backend:8000/" \
    -e RABBITMQ_URL="$RABBITMQ_URL" \
    frontend
cd ..

# Handle Certbot setup if needed
if [ "$USE_CERTBOT" = true ]; then
    echo ""
    echo "=== Setting up Certbot ==="

    # Create directories for Certbot
    mkdir -p certbot/conf certbot/www

    # Generate temporary nginx config for ACME challenge
    sed -e "s|\${DOMAIN}|$DOMAIN|g" \
        "$SCRIPT_DIR/templates/nginx-certbot-temp.conf" > config/nginx-temp.conf

    # Pull latest nginx image
    docker pull nginx:latest

    # Start Nginx temporarily for Certbot
    docker run -d \
        --name wilma-nginx-temp \
        --network wilma-network \
        -p 80:80 \
        -v "$(pwd)/config/nginx-temp.conf:/etc/nginx/nginx.conf:ro" \
        -v "$(pwd)/certbot/www:/var/www/certbot:ro" \
        nginx:latest

    # Run Certbot
    echo ""
    echo "=== Obtaining SSL certificates with Certbot ==="
    docker run --rm \
        --network wilma-network \
        -v "$(pwd)/certbot/conf:/etc/letsencrypt" \
        -v "$(pwd)/certbot/www:/var/www/certbot" \
        certbot/certbot certonly \
        --webroot \
        --webroot-path=/var/www/certbot \
        --email "$CERTBOT_EMAIL" \
        --agree-tos \
        --no-eff-email \
        -d "$DOMAIN" \
        -d "keycloak.$DOMAIN"

    # Stop temporary Nginx
    docker stop wilma-nginx-temp
    docker rm wilma-nginx-temp
    rm config/nginx-temp.conf
fi

# Generate Nginx config from template
echo ""
echo "=== Generating Nginx configuration ==="
sed -e "s|\${DOMAIN}|$DOMAIN|g" \
    "$SCRIPT_DIR/templates/$NGINX_TEMPLATE" > config/nginx.conf

echo "Nginx configuration generated at: config/nginx.conf"

# Set up volume mounts based on configuration
NGINX_PORTS="-p 80:80"
NGINX_VOLUMES="-v $(pwd)/config/nginx.conf:/etc/nginx/nginx.conf:ro"

if [ "$PROTOCOL" = "https" ]; then
    NGINX_PORTS="$NGINX_PORTS -p 443:443"

    if [ "$USE_CERTBOT" = true ]; then
        NGINX_VOLUMES="$NGINX_VOLUMES -v $(pwd)/certbot/conf:/etc/letsencrypt:ro -v $(pwd)/certbot/www:/var/www/certbot:ro"
    else
        # Copy user-provided certificates
        mkdir -p ssl
        cp "$SSL_CERT_PATH" ssl/cert.pem
        cp "$SSL_KEY_PATH" ssl/key.pem
        NGINX_VOLUMES="$NGINX_VOLUMES -v $(pwd)/ssl:/etc/nginx/ssl:ro"
    fi
fi

# Deploy Nginx
echo ""
echo "=== Deploying Nginx ==="
docker pull nginx:latest
docker run -d \
    --name wilma-nginx \
    --network wilma-network \
    --restart unless-stopped \
    $NGINX_PORTS \
    $NGINX_VOLUMES \
    nginx:latest

# Create renewal script if using Certbot
if [ "$USE_CERTBOT" = true ]; then
    cat > renew-certs.sh <<'EOF'
#!/bin/bash

cd "$(dirname "$0")"

echo "Renewing SSL certificates..."
docker run --rm \
    -v "$(pwd)/certbot/conf:/etc/letsencrypt" \
    -v "$(pwd)/certbot/www:/var/www/certbot" \
    certbot/certbot renew

echo "Reloading Nginx..."
docker exec wilma-nginx nginx -s reload

echo "Certificate renewal complete!"
EOF

    chmod +x renew-certs.sh

    RENEW_SCRIPT="$(pwd)/renew-certs.sh"
    RENEW_LOG="$(pwd)/renew.log"
    CRON_JOB="0 0,12 * * * $RENEW_SCRIPT >> $RENEW_LOG 2>&1"

    echo ""
    if command -v crontab >/dev/null 2>&1; then
        ( crontab -l 2>/dev/null | grep -v -F "$RENEW_SCRIPT" || true; echo "$CRON_JOB" ) | crontab -
        echo "Automatic certificate renewal installed via cron (runs twice daily):"
        echo "  $CRON_JOB"
        echo "Renewal output is logged to: $RENEW_LOG"
    else
        echo "NOTE: 'crontab' is not available, so automatic renewal could not be installed."
        echo "The renewal script exists at: $RENEW_SCRIPT"
        echo "Run it periodically yourself (e.g. via a systemd timer) to keep certificates valid."
    fi
fi

echo ""
echo "=== Bootstrap Complete! ==="
echo ""
echo "Services deployed:"
echo "- RabbitMQ: http://127.0.0.1:15672 (${RABBITMQ_USER}/${RABBITMQ_PASS}, local only)"
echo "- Keycloak: ${KEYCLOAK_BASE_URL} (admin user: ${KC_ADMIN_USER})"
echo "- Frontend: ${PROTOCOL}://$DOMAIN"
echo "- Backend: http://localhost:8000"
echo ""
echo "Configuration files (can be edited and reloaded):"
echo "- Keycloak realm: config/wilma-realm.json"
echo "- Nginx: config/nginx.conf"
echo ""
echo "To reload configurations after editing:"
echo "- Keycloak: docker restart wilma-keycloak"
echo "- Nginx: docker exec wilma-nginx nginx -s reload"
echo ""
echo "KEYCLOAK:"
echo "- Admin console: ${KEYCLOAK_BASE_URL} (admin user: ${KC_ADMIN_USER})"
echo "- Realm 'wilma' first user: ${WILMA_USER}"
echo "- Add more realm users anytime in the admin console under realm 'Wilma'."
echo ""

if [ "$USE_CERTBOT" = true ]; then
    echo "CERTIFICATE RENEWAL:"
    echo "- Certificates are valid for 90 days"
    echo "- Automatic renewal is installed via cron (twice daily); no action needed"
    echo "- To renew manually at any time: ./renew-certs.sh"
    echo ""
fi