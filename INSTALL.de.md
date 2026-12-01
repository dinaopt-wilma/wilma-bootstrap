# Wilma installieren

*[English version](INSTALL.md)*

Wilma ist sowohl unter Windows als auch unter Linux verfügbar. Unter Windows wird Wilma lokal auf einem Computer installiert und kann anschließend ausschließlich auf diesem genutzt werden. Unter Linux ist zusätzlich eine Installation auf einem Server möglich, sodass Wilma auch zentral bereitgestellt werden kann. Für die Serverinstallation sind entsprechende IT-Kenntnisse oder technische Unterstützung empfehlenswert.

Voraussetzungen:

- Windows mit Administratorrechten oder Linux
- Mindestens 8 GB (Windows) oder 4 GB (Linux) Arbeitsspeicher und etwa 15 GB freier Speicherplatz
  (davon etwa 11 GB für Wilma, der Rest unter Windows für Ubuntu und Docker
  Desktop)
- Internetverbindung

Die Installation dauert beim ersten Mal etwa 30 bis 60 Minuten, davon etwa
10 bis 20 Minuten für Wilma selbst (Schritt 4).

Wilma benötigt eine Linux-Umgebung und Docker. Dafür werden in den Schritten
1 bis 3 installiert:

- **Ubuntu mit WSL** als Linux-Umgebung (Schritt 1, nur unter Windows)
- **Docker** (Schritt 2)
- Die Hilfsprogramme 'git', 'make' und 'python3-venv' (Schritt 3)

Wenn diese Programme bereits vorhanden sind, weiter mit Schritt 4. Die vollständige
Liste der Voraussetzungen steht in der [README](README.md).

Befehle in den grauen Kästchen mit dem Kopier-Symbol rechts oben im Kasten
kopieren, mit der rechten Maustaste (oder Strg+Umschalt+V) in das Fenster
einfügen und mit Enter bestätigen. Passwörter werden bei der Eingabe nicht
angezeigt.

## 1. WSL installieren (nur Windows)

1. Rechtsklick auf das Windows-Startsymbol (oder **Windows-Taste + X**) →
   **Terminal (Administrator)** bzw. **Windows PowerShell (Administrator)**.
   Rückfrage mit **Ja** bestätigen.
2. Eingeben:

   ```powershell
   wsl --install
   ```

3. Computer neu starten.
4. Nach dem Neustart öffnet sich das Fenster **Ubuntu** (sonst
   **Windows-Taste** drücken, `Ubuntu` eingeben, **Enter**). Benutzernamen und Passwort festlegen und das Passwort
   notieren.

Alle weiteren Befehle werden in diesem Ubuntu-Fenster eingegeben, nicht in
PowerShell oder der Eingabeaufforderung (cmd). Das Ubuntu-Fenster ist an der
Eingabezeile zu erkennen, die mit `$` endet.

## 2. Docker installieren

### Windows: Docker Desktop

1. [Docker Desktop for Windows](https://www.docker.com/products/docker-desktop/)
   herunterladen und mit den Standardeinstellungen installieren.
2. Docker Desktop starten, Anmeldung überspringen und warten, bis unten links
   **Engine running** steht.
3. **Settings** (Zahnrad) → **Resources** → **WSL Integration** → **Ubuntu**
   einschalten → **Apply**.
4. Ubuntu-Fenster schließen und neu öffnen.

![Docker Desktop: WSL-Integration für Ubuntu einschalten](docs/images/docker-wsl-integration.png)

Docker Desktop ist für kleine Unternehmen kostenlos, größere Unternehmen
benötigen ein kostenpflichtiges Abonnement (siehe Nutzungsbedingungen von
Docker).

### Linux: Docker Engine

1. Docker Engine nach der [Anleitung von Docker](https://docs.docker.com/engine/install/)
   für die eigene Distribution installieren.
2. Docker ohne `sudo` nutzbar machen und beim Systemstart starten lassen, siehe
   [Schritte nach der Installation](https://docs.docker.com/engine/install/linux-postinstall/).

## 3. Programme installieren

Ubuntu-Fenster (unter Linux: Terminal) öffnen und folgendes eingeben:

```bash
sudo apt update && sudo apt install -y git make python3-venv
```

Bei der Passwortabfrage das Ubuntu-Passwort aus Schritt 1 eingeben (unter Linux
das eigene Benutzerpasswort). Das Passwort wird beim Tippen nicht angezeigt.

Der Befehl gilt für Ubuntu und Debian. Unter anderen Linux-Distributionen git,
make und python3 mit dem Modul `venv` über die jeweilige Paketverwaltung
installieren.

## 4. Wilma installieren

Ubuntu-Fenster (unter Linux: Terminal) öffnen und folgendes eingeben:

```bash
cd ~ && git clone https://github.com/dinaopt-wilma/wilma-bootstrap.git && cd wilma-bootstrap && bash bootstrap.sh
```

Das Skript stellt einige Fragen, mit 'ENTER' kann die Eingabe übersprungen werden:

| Frage | Eingabe |
|---|---|
| Choose option [1-3] | `1` für eine lokale Installation; `2` oder `3` für einen Server mit eigener Domain und HTTPS (siehe [README](README.md#deployment-options)) |
| Provider type | Enter |
| OpenAI API key | Enter |
| Provider base URL | Enter |
| Model | Enter |
| Keycloak admin username | Enter |
| Keycloak admin password | Passwort festlegen, zweimal eingeben (Eingabe bleibt unsichtbar) |
| Wilma realm - username for the first user | Benutzername festlegen, z. B. `test` |
| Wilma realm - password for the first user | Passwort festlegen, zweimal eingeben (Eingabe bleibt unsichtbar) |

![Beantwortete Fragen des Installationsskripts](docs/images/bootstrap-questions.png)

Benutzername und Passwort des ersten Benutzers ('first user') notieren, sie werden für die
Anmeldung in Wilma gebraucht. Ohne OpenAI-Schlüssel ist die KI-Unterstützung
ausgeschaltet.

Die Installation ist abgeschlossen, wenn `=== Bootstrap Complete! ===` erscheint.
Bis dahin das Fenster nicht schließen, auch wenn sich längere Zeit nichts tut.

![Abschlussmeldung des Installationsskripts](docs/images/bootstrap-complete.png)

## 5. Wilma öffnen

**http://localhost** (auf einem Server: die eigene Domain) im Browser öffnen und
mit dem ersten Benutzer ('first user') aus Schritt 4 anmelden. Bei der ersten
Anmeldung fragt Keycloak nach E-Mail-Adresse, Vorname und Nachname. Die
E-Mail-Adresse wird nicht überprüft.

### Weitere Benutzer anlegen

1. **http://keycloak.localhost** (auf einem Server: `keycloak.<eigene-Domain>`)
   öffnen und als `admin` anmelden.
2. Oben links im Auswahlmenü den Realm **Wilma** auswählen.
3. **Users** → **Add user**, Benutzernamen eingeben (optional auch E-Mail, Vor-
   und Nachname) → **Create**.
4. Reiter **Credentials** → **Set password**, Passwort zweimal eingeben,
   **Temporary** ausschalten → **Save**.

Alle Benutzer arbeiten in derselben Wilma-Instanz und sehen dieselben Daten.
Änderungen anderer Benutzer erscheinen erst nach dem Neuladen der Seite (F5).

## 6. Wilma beenden und starten

Unter Windows läuft Wilma, solange Docker Desktop läuft.

- Zum Beenden von Wilma: Rechtsklick auf das Docker-Symbol in der Taskleiste →
  **Quit Docker Desktop**.
- Zum Starten von Wilma: Docker Desktop öffnen, ein bis zwei Minuten warten,
  **http://localhost** öffnen.

Unter Linux startet Wilma mit dem Docker-Dienst, also auch nach einem Neustart
des Rechners.

Die Daten bleiben jeweils erhalten.

## Wilma entfernen

Löscht Wilma mit allen eingegebenen Daten. Unter Windows zuerst Docker Desktop
starten, dann im Ubuntu-Fenster (unter Linux: Terminal) eingeben:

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

Unter Windows lassen sich Docker Desktop und Ubuntu danach über die
Windows-Einstellungen deinstallieren.

## Fehlerbehebung

| Problem | Lösung |
|---|---|
| `wsl --install` meldet einen Fehler zur Virtualisierung (Windows) | Virtualisierung im BIOS einschalten lassen (IT fragen). |
| `Der Befehl "sudo" ist entweder falsch geschrieben oder konnte nicht gefunden werden` o. Ä. (Windows) | Der Befehl wurde in PowerShell oder cmd eingegeben. Stattdessen das Ubuntu-Fenster öffnen. |
| `The command 'docker' could not be found` | Windows: WSL-Integration in Docker Desktop einschalten (Schritt 2), Ubuntu-Fenster neu öffnen. Linux: Docker Engine installieren (Schritt 2). |
| `docker daemon not reachable` | Windows: Docker Desktop starten und auf **Engine running** warten. Linux: `sudo systemctl start docker`. |
| Das Skript meldet, dass der Benutzer Docker nicht nutzen darf (Linux) | Docker ohne `sudo` nutzbar machen (Schritt 2), danach ab- und wieder anmelden. |
| `destination path 'wilma-bootstrap' already exists` oder `container name "/wilma-..." is already in use` | Frühere Installation wie unter „Wilma entfernen" löschen und Schritt 4 wiederholen. |
| `ports are not available: exposing port TCP 127.0.0.1:5432` | Auf dem Rechner läuft bereits eine PostgreSQL-Datenbank. Windows: unter **Dienste** den Dienst `postgresql…` beenden. Linux: `sudo systemctl stop postgresql`. Danach Wilma wie unter „Wilma entfernen" löschen und Schritt 4 wiederholen. |
| `docker ps` zeigt bei `wilma-ai-service` dauerhaft *Restarting* | Ohne OpenAI-Schlüssel normal. Wilma funktioniert, nur ohne KI-Unterstützung. |
| Installation sehr langsam (Windows) | Befehl aus Schritt 4 unverändert verwenden. `cd ~` sorgt dafür, dass im Linux-Dateisystem statt auf dem Windows-Laufwerk installiert wird. |
| `http://localhost` nicht erreichbar | Ein bis zwei Minuten warten und neu laden. |
