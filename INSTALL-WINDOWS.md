# Installing Wilma on Windows

*[Deutsche Fassung](INSTALL-WINDOWS.de.md)*

Installing Wilma on a single Windows computer. Wilma is then reachable only from
this computer. For an installation on a server, contact your IT department.

Requirements:

- Windows 10 or 11 (64-bit) with administrator rights
- at least 8 GB of RAM and about 15 GB of free disk space
- internet connection

The first installation takes about 30 to 60 minutes.

Wilma requires a Linux environment and Docker. On Windows, steps 1 to 3 install:

- **Ubuntu with WSL** as the Linux environment (step 1)
- **Docker Desktop** as the Docker environment (step 2)
- the helper programs git, make and python3-venv (step 3)

If these programs are already installed, continue with step 4. The full list of
prerequisites is in the [README](README.md).

Copy the commands with the copy icon at the top right of each grey box, paste
them into the window with a right click (or Ctrl+Shift+V) and press Enter. Passwords are not shown while typing.

## 1. Install WSL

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

## 2. Install Docker Desktop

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

## 3. Install programs

```bash
sudo apt update && sudo apt install -y git make python3-venv
```

When asked for a password, enter the Ubuntu password from step 1.

## 4. Install Wilma

```bash
cd ~ && git clone https://github.com/dinaopt/bootstrap.git && cd bootstrap && bash bootstrap.sh
```

The script asks a few questions:

| Question | Input |
|---|---|
| Choose option [1-3] | `1` |
| Provider type | Enter |
| OpenAI API key | Enter |
| Provider base URL | Enter |
| Model | Enter |
| Keycloak admin username | Enter |
| Keycloak admin password | choose a password, enter it twice |
| Wilma realm - username for the first user | choose a user name, e.g. `test` |
| Wilma realm - password for the first user | choose a password, enter it twice |

![Answered questions of the installation script](docs/images/bootstrap-questions.png)

Note down the user name and password of the first user; they are needed to log
in to Wilma. Without an OpenAI key, AI assistance is switched off.

The installation is finished when `=== Bootstrap Complete! ===` appears. Do not
close the window before then, even if nothing seems to happen for a while.

![Completion message of the installation script](docs/images/bootstrap-complete.png)

## 5. Open Wilma

Open **http://localhost** in the browser and log in with the first user.

Further users: open **http://keycloak.localhost**, log in as `admin`, then
**Wilma** → **Users** → **Add user**.

## Stopping and starting

Wilma runs as long as Docker Desktop is running. Stop: Docker icon in the taskbar
→ **Quit Docker Desktop**. Start: open Docker Desktop, wait one or two minutes,
open **http://localhost**. Data is kept.

## Removing Wilma

Deletes Wilma including all data entered:

```bash
cd ~/bootstrap
docker rm -fv wilma-nginx wilma-nginx-temp wilma-frontend wilma-backend \
              wilma-keycloak wilma-keycloak-db wilma_db \
              wilma-ai-service wilma-lexservice wilma-rabbitmq 2>/dev/null || true
docker volume rm wilma-keycloak-db-data 2>/dev/null || true
docker network rm wilma-network 2>/dev/null || true
docker rmi -f frontend backend ai-service lexservice 2>/dev/null || true
sudo rm -rf wilma-stack
cd ~ && rm -rf ~/bootstrap
```

Docker Desktop and Ubuntu can then be uninstalled through the Windows settings.

## Troubleshooting

| Problem | Solution |
|---|---|
| `wsl --install` reports an error about virtualisation | Virtualisation must be enabled in the BIOS (ask your IT department). |
| `'sudo' is not recognized as an internal or external command` or similar | The command was entered in PowerShell or cmd. Open the Ubuntu window instead. |
| `The command 'docker' could not be found` | Switch on WSL integration in Docker Desktop (step 2.3), reopen the Ubuntu window. |
| `docker daemon not reachable` | Start Docker Desktop and wait for **Engine running**. |
| `destination path 'bootstrap' already exists` or `container name "/wilma-..." is already in use` | Remove the earlier installation as described under *Removing Wilma* and repeat step 4. |
| Installation is very slow | Use the command from step 4 unchanged. `cd ~` ensures the installation runs in the Linux file system instead of on the Windows drive. |
| `http://localhost` not reachable | Wait one or two minutes and reload. |
