# Wilma Bootstrap

```
__        ___ _
\ \      / (_) |_ __ ___   __ _
 \ \ /\ / /| | | '_ ` _ \ / _` |
  \ V  V / | | | | | | | | (_| |
   \_/\_/  |_|_|_| |_| |_|\__,_|
 ____              _       _
| __ )  ___   ___ | |_ ___| |_ _ __ __ _ _ __
|  _ \ / _ \ / _ \| __/ __| __| '__/ _` | '_ \
| |_) | (_) | (_) | |_\__ \ |_| | | (_| | |_) |
|____/ \___/ \___/ \__|___/\__|_|  \__,_| .__/
                                        |_|
```

This is the Wilma Bootstrap, ready to set everything up!

**Installationsanleitung:** [Schritt für Schritt auf Deutsch](INSTALL.de.md)<br>
**Installation guide:** [step by step in English](INSTALL.md)

> **Maintenance status:** This repository is no longer actively maintained. Last updated in November 2026.

Funded by the European Union and the State of North Rhine-Westphalia
(EFRE/JTF NRW 2021–2027). See [Funding notice](#funding-notice) for details.

Part of **Wilma**, a tool for conducting double materiality analyses and acting on
the results. Wilma helps organisations identify the sustainability topics that
matter most to them, in a participatory way, for ESRS reporting and voluntary
reports according to the voluntary standard (VS) alike.

This repo holds the setup script for Wilma. It clones the other four repositories, builds them and starts the whole stack, including Keycloak, PostgreSQL, RabbitMQ and Nginx.

## The Wilma stack

| Repo | Purpose |
|------|---------|
| [`wilma-bootstrap`](https://github.com/dinaopt-wilma/wilma-bootstrap) | Automated setup of the whole stack (this repo) |
| [`wilma-frontend`](https://github.com/dinaopt-wilma/wilma-frontend) | Web interface |
| [`wilma-backend`](https://github.com/dinaopt-wilma/wilma-backend) | API and data layer |
| [`wilma-ai-service`](https://github.com/dinaopt-wilma/wilma-ai-service) | Optional AI assistance |
| [`wilma-lexservice`](https://github.com/dinaopt-wilma/wilma-lexservice) | Lexicon and definition lookup |


## Requirements

This setup requires:
- a UNIX-like environment (Linux/macOS/WSL)
- Docker installed and running (your user must be allowed to use it)
- git installed
- make installed
- python3 installed, including the `venv` module (`python3-venv` on Debian/Ubuntu)
- `crontab` (optional) — only needed to auto-install certificate renewal when using Let's Encrypt

The script checks all of these at startup and aborts with an explanatory message if
anything is missing.

For a step-by-step guide on Windows and Linux that also installs these
prerequisites, see [INSTALL.md](INSTALL.md) (German: [INSTALL.de.md](INSTALL.de.md)).

For a local installation on a single computer, choose HTTP only (option 1); it uses
`localhost` automatically and does not ask for a domain.

For a server installation (options 2 and 3), you need a domain and the subdomain
`keycloak.<your-domain>`. Ask your network administrator to route both to your host.

Wilma offers an AI-Service for AI assistance. It currently supports OpenAI-like services
and Ollama. For OpenAI, you need an API key from whoever manages OpenAI access in your
organisation.

AI assistance is purely optional. If it is not needed, you may leave the configuration
empty. The AI-Service container will still attempt to start; it is safe to simply shut
it down.

**The deployment will take a while.** Wait a few minutes before stopping a seemingly
stuck process.

## Quick Start

```bash
bash bootstrap.sh
```

Follow the prompts to configure your deployment (see [What the script asks you](#what-the-script-asks-you) below).

## Directory Structure

```
.
├── bootstrap.sh                     # Main deployment script
├── templates/                       # Configuration templates
│   ├── wilma-realm.json             # Wilma realm configuration
│   ├── nginx-http.conf              # Nginx config for HTTP
│   ├── nginx-https.conf             # Nginx config for HTTPS (own certs)
│   ├── nginx-https-certbot.conf     # Nginx config for Certbot/Let's Encrypt
│   └── nginx-certbot-temp.conf      # Temporary Nginx config used during the ACME challenge (internal)
├── docs/                            # Funding logo and images for the installation guides
├── INSTALL.md                       # Step-by-step installation guide (English)
├── INSTALL.de.md                    # Step-by-step installation guide (German)
└── README.md                        # This file
```

After running the script, a `wilma-stack/` directory will be created with all source
code (cloned repositories) and the final generated configuration.

## What the script asks you

The script prompts for configuration in this order:

1. **HTTPS configuration** — choose one of three options (see [Deployment Options](#deployment-options)).
   For options 2 and 3 you are asked for your base domain; option 1 uses `localhost`
   automatically.
2. **AI-Service configuration**
   - Provider type `[openai/ollama]` (default: `openai`)
   - OpenAI API key (only asked when provider type is `openai`)
   - Provider base URL (optional, press Enter to skip)
   - Model (default: `gpt-5.6-terra`)
3. **Keycloak configuration**
   - Admin username (default: `admin`)
   - Admin password (entered twice for confirmation)
   - Username for the first Wilma realm user
   - Password for the first Wilma realm user (entered twice for confirmation)

There is **no separate database prompt** — the bundled PostgreSQL databases are
created automatically by the script.

## Customization Before Deployment

### Edit Keycloak Configuration

Edit `templates/wilma-realm.json` to customize:
- Configure realm settings
- Set up roles and permissions
- Add default clients/users

The first realm user you enter during the prompts is injected into this realm
automatically; you do not need to add it to the template.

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
Best for development or internal networks. Uses `localhost` automatically — you are
**not** asked for a domain.

```
Choose option [1-3]: 1
```

### Option 2: HTTPS with Your Own Certificates
Use this if you already have SSL certificates (e.g., from your organization's CA).
`localhost` is allowed here (e.g. for a self-signed local HTTPS setup).

```
Choose option [1-3]: 2
Enter your domain name (e.g., example.com): example.com
Path to SSL certificate file: /path/to/certificate.crt
Path to SSL certificate key file: /path/to/private.key
```

### Option 3: HTTPS with Certbot/Let's Encrypt
Automatic SSL certificates from Let's Encrypt (recommended for production).
A real, public domain is required — `localhost` is rejected here.

**Prerequisites:**
- DNS A records for **both** `<domain>` and `keycloak.<domain>` pointing to your server's public IP
- Ports 80 and 443 accessible from the internet
- Valid email address for Let's Encrypt notifications

```
Choose option [1-3]: 3
Enter your domain name (e.g., example.com): example.com
Enter email for Let's Encrypt notifications: admin@example.com
```

## Post-Deployment Configuration

After deployment, configuration files are in `wilma-stack/config/`:
- `wilma-realm.json` - Keycloak realm configuration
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

**Automatic renewal:** the script installs a cron job automatically (if `crontab` is
available) that runs the renewal twice daily (`0 0,12 * * *`) and logs to
`wilma-stack/renew.log`. No further action is required.

If `crontab` is not available, the renewal script is still created but not scheduled —
run it periodically yourself (e.g. via a systemd timer).

**Manual renewal at any time:**
```bash
cd wilma-stack
bash renew-certs.sh
```

## Services

After deployment, the following services are available:

- **Frontend:** `http(s)://<your-domain>` (`http://localhost` for HTTP only)
- **Keycloak:** `http(s)://keycloak.<your-domain>` (admin user: the username you chose during setup)
- **Backend:** `http://localhost:8000` (bound to loopback only, not exposed publicly)
- **RabbitMQ Management:** `http://127.0.0.1:15672` (`wilma`/`wilma`, local only)

## Users and shared data

The bootstrap runs the backend in single-database mode (`MULTIUSER=false`). All
users of an installation work on the same data, which suits a team carrying out
one materiality analysis together.

The first realm user entered during setup can log in to the frontend right away.
On first login, Keycloak asks for an email address, first name and last name; the
email address is not verified.

To add more users:

1. Open the Keycloak admin console (`http(s)://keycloak.<your-domain>`, or
   `http://keycloak.localhost` for option 1) and log in with the admin account
   from setup.
2. Select the realm **Wilma** in the drop-down at the top left. Users in the
   preselected realm **Keycloak** (master) cannot log in to Wilma.
3. **Users** → **Add user**, enter a user name → **Create**.
4. **Credentials** tab → **Set password**, switch off **Temporary** → **Save**.

Several users can work at the same time, with two limitations: changes by other
users appear only after reloading the page, and if two users save the same entry,
the version saved last is kept without warning. Agree on who edits which section.

### Separate data per user

The backend can also create a separate database for each user (multiuser mode, see
[`wilma-backend`](https://github.com/dinaopt-wilma/wilma-backend)). To use it, replace the
line `-e MULTIUSER=false \` in the backend's `docker run` command in `bootstrap.sh`
with:

```bash
    -e MULTIUSER=true \
    -v /var/run/docker.sock:/var/run/docker.sock \
```

The backend then starts one PostgreSQL container per user (`db_<user-id>`, host
ports 5400–5500 on `127.0.0.1` only, no password). Remove the
containers with:

```bash
docker rm -fv $(docker ps -aq --filter "name=^db_")
```

## Uninstalling / Removing the Stack

The following block removes **everything** the bootstrap created. It is safe to run at
any time and in any state — containers that were never created or are already stopped
are simply skipped, so you do **not** need to know which parts of the stack are
currently running. Run it from the directory that contains `bootstrap.sh`.

**Warning:** this deletes all data (Keycloak realm, users, application database) and
the issued SSL certificates. Back up anything you still need first.

```bash
# 1. Stop and remove all Wilma containers (-v also drops their anonymous volumes)
docker rm -fv wilma-nginx wilma-nginx-temp wilma-frontend wilma-backend \
              wilma-keycloak wilma-keycloak-db wilma_db \
              wilma-ai-service wilma-lexservice wilma-rabbitmq 2>/dev/null || true

# 2. Remove the persistent Keycloak database volume
docker volume rm wilma-keycloak-db-data 2>/dev/null || true

# 3. Remove the Docker network
docker network rm wilma-network 2>/dev/null || true

# 4. Remove the images built by the bootstrap (optional)
docker rmi -f frontend backend ai-service lexservice 2>/dev/null || true

# 5. Remove the certificate renewal cron job (only present for Certbot deployments)
if crontab -l >/dev/null 2>&1; then
    crontab -l 2>/dev/null | grep -v -F 'renew-certs.sh' | crontab -
fi

# 6. Remove the generated stack directory (sources, config, certificates, logs)
#    sudo is required because Certbot writes its files as root
sudo rm -rf wilma-stack
```

Afterwards the host only contains this repository again — running `bash bootstrap.sh`
gives you a clean, fresh deployment.

The base images pulled from Docker Hub (`postgres:18`, `nginx:1.30`,
`rabbitmq:3-management`, `quay.io/keycloak/keycloak:26.8`, `certbot/certbot`) are
intentionally kept, since other projects on the same host may use them. Remove them
with `docker image prune -a` if you want to reclaim that disk space as well.

## Security Recommendations

1. **Use strong passwords** for the Keycloak admin and realm users when prompted.
2. **Use HTTPS** in production (Option 2 or 3).
3. **Keep certificates up to date** (auto-renewed via cron if using Certbot).
4. **RabbitMQ** management and the **PostgreSQL** database are already restricted to localhost.
5. **Configure your firewall** to only allow necessary ports (80, 443).

## Authors
Wilma was developed at the Westphalian University of Applied Sciences in the research project DiNaOpt4KMU by: 
- Agnes Widera
- Calvin Hünting
- Yannik Knist

## Licence

Copyright © 2024–2027, Westfälische Hochschule; Neidenburger Straße 43,
45897 Gelsenkirchen.

Licensed under the EUPL, Version 1.2 or – as soon as approved by the European
Commission – subsequent versions of the EUPL (the "Licence").

## Funding notice

<img src="docs/funding.png" alt="Kofinanziert von der Europäischen Union / Ministerium für Wirtschaft, Industrie, Klimaschutz und Energie des Landes Nordrhein-Westfalen" width="600">

This research project is supported and co-funded by the European Union and the
State of North Rhine-Westphalia through the "Regio.NRW – Transformation" funding
programme under the EFRE/JTF Programme NRW 2021–2027 (funding reference
EFRE-20600012).

Dieses Forschungsprojekt wird im Rahmen des Förderprogramms „Regio.NRW –
Transformation" des EFRE/JTF-Programms NRW 2021–2027 (Förderkennzeichen
EFRE-20600012) von der Europäischen Union und dem Land Nordrhein-Westfalen
unterstützt und kofinanziert.
