# Wilma Bootstrap

This is Wilma Bootstrap, ready to set up stuff!

For this script to work, the following is required:

- A Unix-Like environment (Linux/MacOS)
- Docker installed on the system
- Git installed on the system

For a smooth setup, you should consult your network administrator and ask for a domain. You will be asked to provide it. You will also need a subdomain (keycloak.<your-domain>). Ask your network administrator to route both to the host server you chose.

If you are just testing locally, you can simply provide "localhost" as the domain.

If you want AI-Assistance, you will either need an openai API-Key (consult the OpenAI docs) or an ollama instance. However, this is optional, and you can use Wilma without providing any of those. The AI Service will be launched, but you can safely stop it.

**The setup will take a while.** Wait a few minutes before attempting to re-run if it seems to get stuck somewhere.

## Services
The bootstrap script will set up:

- A RabbitMQ Instance
- A Keycloak server (for authentication)
- A LexService instance
- An AIService instance
- A Wilma Backend instance
- A Wilma Frontend instance
- A PostgreSQL instance for your data
- An Nginx configured to accept connection to: <your-domain> and keycloak.<your-domain>

This will accept http connections. If you want https (recommended), please consult your networking team to modify the nginx settings here.

## Manual Steps
Once the setup runs, you need to configure the Keycloak server. This is done as follows:
