#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== Wilma Stack Bootstrap ==="
echo ""

LEXSERVICE_REPO="https://gitlab.w-hs.de/softwaretechnik/esg-reporting/lexservice.git"
AISERVICE_REPO="https://gitlab.w-hs.de/softwaretechnik/esg-reporting/ai-service.git"
BACKEND_REPO="https://gitlab.w-hs.de/softwaretechnik/esg-reporting/wilma-backend.git"
FRONTEND_REPO="https://gitlab.w-hs.de/softwaretechnik/esg-reporting/wilma"

# Check that template files exist
if [ ! -f "$SCRIPT_DIR/templates/wilma-realm.json" ]; then
    echo "Error: Template file not found: $SCRIPT_DIR/templates/wilma-realm.json"
    echo "Please ensure all template files are in the templates/ directory"
    exit 1
fi

# User inputs
read -p "Enter your domain name (e.g., example.com): " DOMAIN

echo ""
echo "HTTPS Configuration:"
echo "1) HTTP only"
echo "2) HTTPS with your own certificates"
echo "3) HTTPS with Certbot/Let's Encrypt (automatic)"
read -p "Choose option [1-3]: " HTTPS_OPTION

case $HTTPS_OPTION in
    2)
        PROTOCOL="https"
        USE_CERTBOT=false
        NGINX_TEMPLATE="nginx-https.conf"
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
        read -p "Enter email for Let's Encrypt notifications: " CERTBOT_EMAIL
        echo ""
        echo "IMPORTANT: Before continuing, ensure:"
        echo "  - Your domain DNS A records point to this server's public IP"
        echo "  - Port 80 and 443 are accessible from the internet"
        echo "  - No other services are using these ports"
        echo ""
        read -p "Press Enter to continue or Ctrl+C to abort..."
        ;;
    *)
        PROTOCOL="http"
        USE_CERTBOT=false
        NGINX_TEMPLATE="nginx-http.conf"
        ;;
esac

KEYCLOAK_BASE_URL="${PROTOCOL}://keycloak.$DOMAIN"

echo ""
echo "--- Database Configuration ---"
read -p "Database Host [localhost]: " DB_HOST
DB_HOST=${DB_HOST:-localhost}
read -p "Database Port [5432]: " DB_PORT
DB_PORT=${DB_PORT:-5432}
read -p "Database Name [postgres]: " DB_NAME
DB_NAME=${DB_NAME:-postgres}
read -p "Database User [postgres]: " DB_USER
DB_USER=${DB_USER:-postgres}
read -s -p "Database Password: " DB_PASSWORD
echo ""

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

# Create config directory
mkdir -p config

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

# Generate Keycloak realm config from template
echo ""
echo "=== Generating Keycloak realm configuration ==="
sed -e "s|\${DOMAIN}|$DOMAIN|g" \
    -e "s|\${PROTOCOL}|$PROTOCOL|g" \
    "$SCRIPT_DIR/templates/wilma-realm.json" > config/wilma-realm.json

echo "Keycloak configuration generated at: config/wilma-realm.json"

# Deploy Keycloak
echo ""
echo "=== Deploying Keycloak ==="
docker run -d \
    --name wilma-keycloak \
    --network wilma-network \
    -p 8080:8080 \
    -e KEYCLOAK_ADMIN=admin \
    -e KEYCLOAK_ADMIN_PASSWORD=admin \
    -v "$(pwd)/config/wilma-realm.json:/opt/keycloak/data/import/wilma-realm.json" \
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

# Dynamische Datenbank-URL aus Benutzereingaben aufbauen
export DB_URL="postgresql://${DB_USER}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}"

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
    -e DB_URL="$DB_URL" \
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

# Handle Certbot setup if needed
if [ "$USE_CERTBOT" = true ]; then
    echo ""
    echo "=== Setting up Certbot ==="

    # Create directories for Certbot
    mkdir -p certbot/conf certbot/www

    # Generate temporary nginx config for ACME challenge
    sed -e "s|\${DOMAIN}|$DOMAIN|g" \
        "$SCRIPT_DIR/templates/nginx-certbot-temp.conf" > config/nginx-temp.conf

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
    docker run -it --rm \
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
docker run -d \
    --name wilma-nginx \
    --network wilma-network \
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

    echo ""
    echo "NOTE: A certificate renewal script has been created: renew-certs.sh"
    echo "You can set up a cron job to run this periodically (e.g., monthly):"
    echo "  0 0 1 * * cd $(pwd) && ./renew-certs.sh >> renew.log 2>&1"
fi

echo ""
echo "=== Bootstrap Complete! ==="
echo ""
echo "Services deployed:"
echo "- RabbitMQ: http://localhost:15672 (guest/guest)"
echo "- Keycloak: ${KEYCLOAK_BASE_URL} (admin/admin)"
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
echo "MANUAL STEPS REQUIRED:"
echo "1. Access Keycloak at ${KEYCLOAK_BASE_URL} with user admin and password admin"
echo "2. Create a permanent admin user"
echo "3. Create users under the realm Wilma"
echo ""

if [ "$USE_CERTBOT" = true ]; then
    echo "CERTIFICATE RENEWAL:"
    echo "- Certificates are valid for 90 days"
    echo "- Run ./renew-certs.sh to renew certificates"
    echo "- Consider setting up a cron job for automatic renewal"
    echo ""
fi