# Installing Wilma

*[Deutsche Fassung](INSTALL.de.md)*

Wilma runs on Windows and Linux. On Windows, Wilma is installed locally on a
single computer and is then reachable only from this computer. On Linux, it can
also be installed on a server; IT knowledge or support is recommended for this.

Requirements:

- Windows with administrator rights, or Linux
- at least 8 GB (Windows) or 4 GB (Linux) of RAM and about 15 GB of free disk space (about 11 GB for
  Wilma, the rest on Windows for Ubuntu and Docker Desktop)
- internet connection

The first installation takes about 30 to 60 minutes, of which about 10 to 20
minutes for Wilma itself (step 4).

Wilma requires a Linux environment and Docker. Steps 1 to 3 install:

- **Ubuntu with WSL** as the Linux environment (step 1, Windows only)
- **Docker** (step 2)
- The helper programs 'git', 'make' and 'python3-venv' (step 3)

If these programs are already installed, continue with step 4. The full list of
prerequisites is in the [README](README.md).

Copy the commands with the copy icon at the top right of each grey box, paste
them into the window with a right click (or Ctrl+Shift+V) and press Enter. Passwords are not shown while typing.

## 1. Install WSL (Windows only)

1. Right-click the Windows Start button (or press **Windows key + X**) →
   **Terminal (Admin)** or **Windows PowerShell (Admin)**. Confirm the prompt
   with **Yes**.
2. Enter:

   ```powershell
   wsl --install
   ```

3. Restart the computer.
4. After the restart, the **Ubuntu** window opens (otherwise press the
   **Windows key**, type `Ubuntu`, press **Enter**). Choose a user name and password and note down the password.

All further commands are entered in this Ubuntu window, not in PowerShell or the
Command Prompt (cmd). The Ubuntu window can be recognised by the input line
ending in `$`.

## 2. Install Docker

### Windows: Docker Desktop

1. Download [Docker Desktop for Windows](https://www.docker.com/products/docker-desktop/)
   and install it with the default settings.
2. Start Docker Desktop, skip the sign-in and wait until **Engine running**
   appears at the bottom left.
3. **Settings** (gear icon) → **Resources** → **WSL Integration** → switch on
   **Ubuntu** → **Apply**.
4. Close the Ubuntu window and open it again.

![Docker Desktop: enabling WSL integration for Ubuntu](docs/images/docker-wsl-integration.png)

Docker Desktop is free for small businesses; larger businesses need a paid
subscription (see Docker's terms of use).

### Linux: Docker Engine

1. Install Docker Engine for your distribution following
   [Docker's instructions](https://docs.docker.com/engine/install/).
2. Make Docker usable without `sudo` and start it on boot, see the
   [post-installation steps](https://docs.docker.com/engine/install/linux-postinstall/).

## 3. Install programs

Open the Ubuntu window (on Linux: a terminal) and enter:

```bash
sudo apt update && sudo apt install -y git make python3-venv
```

When asked for a password, enter the Ubuntu password from step 1 (on Linux, your own user password). The password is not shown while typing.

This command applies to Ubuntu and Debian. On other Linux distributions, install
git, make and python3 with the `venv` module using your package manager.

## 4. Install Wilma

Open the Ubuntu window (on Linux: a terminal) and enter:

```bash
cd ~ && git clone https://github.com/dinaopt-wilma/wilma-bootstrap.git && cd wilma-bootstrap && bash bootstrap.sh
```

The script asks a few questions; press 'ENTER' to skip an input:

| Question | Input |
|---|---|
| Choose option [1-3] | `1` for a local installation; `2` or `3` for a server with your own domain and HTTPS (see [README](README.md#deployment-options)) |
| Provider type | Enter |
| OpenAI API key | Enter |
| Provider base URL | Enter |
| Model | Enter |
| Keycloak admin username | Enter |
| Keycloak admin password | choose a password, enter it twice (input stays invisible) |
| Wilma realm - username for the first user | choose a user name, e.g. `test` |
| Wilma realm - password for the first user | choose a password, enter it twice (input stays invisible) |

![Answered questions of the installation script](docs/images/bootstrap-questions.png)

Note down the user name and password of the first user ('first user'); they are needed to log
in to Wilma. Without an OpenAI key, AI assistance is switched off.

The installation is finished when `=== Bootstrap Complete! ===` appears. Do not
close the window before then, even if nothing seems to happen for a while.

![Completion message of the installation script](docs/images/bootstrap-complete.png)

## 5. Open Wilma

Open **http://localhost** (on a server: your own domain) in the browser and log in
with the first user ('first user') from step 4. On first login, Keycloak asks for
an email address, first name and last name. The email address is not verified.

### Adding further users

1. Open **http://keycloak.localhost** (on a server: `keycloak.<your-domain>`) and
   log in as `admin`.
2. Select the realm **Wilma** in the drop-down at the top left.
3. **Users** → **Add user**, enter a user name (optionally also email, first and
   last name) → **Create**.
4. **Credentials** tab → **Set password**, enter the password twice, switch off
   **Temporary** → **Save**.

All users work in the same Wilma instance and see the same data. Changes by
other users appear only after reloading the page (F5).

## 6. Stopping and starting Wilma

On Windows, Wilma runs as long as Docker Desktop is running.

- To stop Wilma: right-click the Docker icon in the taskbar → **Quit Docker
  Desktop**.
- To start Wilma: open Docker Desktop, wait one or two minutes, open
  **http://localhost**.

On Linux, Wilma starts with the Docker service, including after a restart of the
computer.

Data is kept in both cases.

## Removing Wilma

Deletes Wilma including all data entered. On Windows, start Docker Desktop first,
then enter in the Ubuntu window (on Linux: a terminal):

```bash
cd ~/wilma-bootstrap
docker rm -fv wilma-nginx wilma-nginx-temp wilma-frontend wilma-backend \
              wilma-keycloak wilma-keycloak-db wilma_db \
              wilma-ai-service wilma-lexservice wilma-rabbitmq 2>/dev/null || true
docker volume rm wilma-keycloak-db-data 2>/dev/null || true
docker network rm wilma-network 2>/dev/null || true
docker rmi -f frontend backend ai-service lexservice 2>/dev/null || true
cd ~ && sudo rm -rf ~/wilma-bootstrap
```

On Windows, Docker Desktop and Ubuntu can then be uninstalled through the Windows
settings.

## Troubleshooting

| Problem | Solution |
|---|---|
| `wsl --install` reports an error about virtualisation (Windows) | Virtualisation must be enabled in the BIOS (ask your IT department). |
| `'sudo' is not recognized as an internal or external command` or similar (Windows) | The command was entered in PowerShell or cmd. Open the Ubuntu window instead. |
| `The command 'docker' could not be found` | Windows: switch on WSL integration in Docker Desktop (step 2), reopen the Ubuntu window. Linux: install Docker Engine (step 2). |
| `docker daemon not reachable` | Windows: start Docker Desktop and wait for **Engine running**. Linux: `sudo systemctl start docker`. |
| The script reports that your user is not allowed to use Docker (Linux) | Make Docker usable without `sudo` (step 2), then log out and back in. |
| `destination path 'wilma-bootstrap' already exists` or `container name "/wilma-..." is already in use` | Remove the earlier installation as described under *Removing Wilma* and repeat step 4. |
| `ports are not available: exposing port TCP 127.0.0.1:5432` | A PostgreSQL database is already running on the computer. Windows: stop the `postgresql…` service under **Services**. Linux: `sudo systemctl stop postgresql`. Then remove Wilma as described under *Removing Wilma* and repeat step 4. |
| `docker ps` shows `wilma-ai-service` as *Restarting* | Normal without an OpenAI key. Wilma works, just without AI assistance. |
| Installation is very slow (Windows) | Use the command from step 4 unchanged. `cd ~` ensures the installation runs in the Linux file system instead of on the Windows drive. |
| `http://localhost` not reachable | Wait one or two minutes and reload. |
