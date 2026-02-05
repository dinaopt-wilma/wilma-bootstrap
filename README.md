# Wilma Bootstrap
This is Wilma Bootstrap, ready to set stuff up!

This setup requires:
- a UNIX-like environment (Linux/macOS/WSL)
- Docker installed
- git installed
- make installed

You will want to ask your network administrator for a domain as you will be asked to provide one. Furthermore, you'll need a subdomain: keycloak.<your-domain>. Ask your network team to route both to your host.

For testing purposes, you may simply input "localhost" and use the simple http setup.

Wilma offers an AI-Service for AI assistance. It currently supports OpenAI-like services and ollama. In case of OpenAI, you will need an API key. Ask your OpenAI administrators for one.

AI-Assistance is purely optional. If it is not needed, you may leave the configuration empty. It will still attempt to start - it is safe to simply shut down the container.

**The deployment will take a while.** Wait a few minutes before stopping a seemingly stuck process.

## Quick Start

```bash
./bootstrap.sh
```

Follow the prompts to configure your deployment.

## Directory Structure

```
.
├── bootstrap.sh              # Main deployment script
├── templates/                # Configuration templates
│   ├── keycloak-realm.json  # Keycloak realm configuration
│   ├── nginx-http.conf      # Nginx config for HTTP
│   ├── nginx-https.conf     # Nginx config for HTTPS (own certs)
│   └── nginx-https-certbot.conf  # Nginx config for Certbot/Let's Encrypt
└── README.md                # This file
```

After running the script, a `wilma-stack/` directory will be created with all source code and final configuration.

## Customization Before Deployment

### Edit Keycloak Configuration

Edit `templates/keycloak-realm.json` to customize:
- Configure realm settings
- Set up roles and permissions
- Add default users

**Available variables:**
- `${DOMAIN}` - Your domain name
- `${PROTOCOL}` - `http` or `https`

### Edit Nginx Configuration

Edit the appropriate template file:
- `templates/nginx-http.conf` - For HTTP deployments
- `templates/nginx-https.conf` - For HTTPS with your own certificates
- `templates/nginx-https-certbot.conf` - For Certbot/Let's Encrypt

**Available variables:**
- `${DOMAIN}` - Your domain name

## Deployment Options

### Option 1: HTTP Only
Best for development or internal networks.

```
Choose option [1-3]: 1
```

### Option 2: HTTPS with Your Own Certificates
Use this if you already have SSL certificates (e.g., from your organization's CA).

```
Choose option [1-3]: 2
Path to SSL certificate file: /path/to/certificate.crt
Path to SSL certificate key file: /path/to/private.key
```

### Option 3: HTTPS with Certbot/Let's Encrypt
Automatic SSL certificates from Let's Encrypt (recommended for production).

**Prerequisites:**
- Domain DNS A records pointing to your server's public IP
- Ports 80 and 443 accessible from the internet
- Valid email address for Let's Encrypt notifications

```
Choose option [1-3]: 3
Enter email for Let's Encrypt notifications: admin@example.com
```

## Post-Deployment Configuration

After deployment, configuration files are in `wilma-stack/config/`:
- `keycloak-realm.json` - Keycloak realm configuration
- `nginx.conf` - Nginx configuration

### Reloading Configurations

After editing configuration files:

**Keycloak:**
```bash
docker restart wilma-keycloak
```

**Nginx:**
```bash
docker exec wilma-nginx nginx -s reload
```

## Certificate Renewal (Certbot Only)

If you chose Certbot, a renewal script is created at `wilma-stack/renew-certs.sh`.

**Manual renewal:**
```bash
cd wilma-stack
./renew-certs.sh
```

**Automatic renewal with cron:**
```bash
# Edit crontab
crontab -e

# Add this line (runs monthly on the 1st at midnight)
0 0 1 * * cd /path/to/wilma-stack && ./renew-certs.sh >> renew.log 2>&1
```

## Services

After deployment, the following services are available:

- **Frontend:** `http(s)://your-domain.com`
- **Keycloak:** `http(s)://keycloak.your-domain.com` (admin/admin)
- **Backend:** `http://localhost:8000`
- **RabbitMQ Management:** `http://localhost:15672` (guest/guest)

## Manual Steps After Deployment

1. Access Keycloak at your configured URL
2. Login with username `admin` and password `admin`
3. Create a permanent admin user with a strong password
4. Create users under the `wilma` realm
5. **Important:** Delete or disable the default admin account

## Security Recommendations

1. **Change default passwords** immediately after deployment
2. **Use HTTPS** in production (Option 2 or 3)
3. **Keep certificates up to date** (auto-renew if using Certbot)
4. **Restrict RabbitMQ** management interface to localhost only
5. **Configure firewall** to only allow necessary ports (80, 443)
