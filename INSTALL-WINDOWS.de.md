# Wilma unter Windows installieren

*[English version](INSTALL-WINDOWS.md)*

Wilma kann entweder lokal auf einem einzelnen Windows-Computer installiert werden (Wilma ist danach nur
auf diesem Computer erreichbar) ODER auf einem Server (IT-Kenntnisse / Support ist dafür empfehlenswert).

Voraussetzungen:

- Windows 10 oder 11 (64 Bit) mit Administratorrechten
- Mindestens 8 GB Arbeitsspeicher und etwa 15 GB freier Speicherplatz
- Internetverbindung

Die Installation dauert beim ersten Mal etwa 30 bis 60 Minuten.

Wilma benötigt eine Linux-Umgebung und Docker. Unter Windows werden dafür in den
Schritten 1 bis 3 installiert:

- **Ubuntu mit WSL** als Linux-Umgebung (Schritt 1)
- **Docker Desktop** als Docker-Umgebung (Schritt 2)
- Die Hilfsprogramme 'git', 'make' und 'python3-venv' (Schritt 3)

Wenn diese Programme bereits vorhanden sind, weiter mit Schritt 4. Die vollständige
Liste der Voraussetzungen steht in der [README](README.md).

Befehle in den grauen Kästchen mit dem Kopier-Symbol rechts oben im Kasten
kopieren, mit der rechten Maustaste (oder Strg+Umschalt+V) in das Fenster
einfügen und mit Enter bestätigen. Passwörter werden bei der Eingabe nicht
angezeigt.

## 1. WSL installieren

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

## 2. Docker Desktop installieren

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

## 3. Programme installieren

Ubuntu-Fenster öffnen und folgendes eingeben:

```bash
sudo apt update && sudo apt install -y git make python3-venv
```

Bei der Passwortabfrage das Ubuntu-Passwort aus Schritt 1 eingeben.

## 4. Wilma installieren

Ubuntu-Fenster öffnen und folgendes eingeben:

```bash
cd ~ && git clone https://github.com/dinaopt/bootstrap.git && cd bootstrap && bash bootstrap.sh
```

Das Skript stellt einige Fragen, mit 'ENTER' kann die Eingabe übersprungen werden:

| Frage | Eingabe |
|---|---|
| Choose option [1-3] | z. B. `1` (bei lokaler Anwendung) |
| Provider type | Enter |
| OpenAI API key | Enter |
| Provider base URL | Enter |
| Model | Enter |
| Keycloak admin username | Enter |
| Keycloak admin password | Passwort festlegen, zweimal eingeben |
| Wilma realm - username for the first user | Benutzername festlegen, z. B. `test` |
| Wilma realm - password for the first user | Passwort festlegen, zweimal eingeben |

![Beantwortete Fragen des Installationsskripts](docs/images/bootstrap-questions.png)

Benutzername und Passwort des ersten Benutzers ('first user') notieren, sie werden für die
Anmeldung in Wilma gebraucht. Ohne OpenAI-Schlüssel ist die KI-Unterstützung
ausgeschaltet.

Die Installation ist abgeschlossen, wenn `=== Bootstrap Complete! ===` erscheint.
Bis dahin das Fenster nicht schließen, auch wenn sich längere Zeit nichts tut.

![Abschlussmeldung des Installationsskripts](docs/images/bootstrap-complete.png)

## 5. Wilma öffnen

**http://localhost** im Browser öffnen und mit dem ersten Benutzer ('first user') aus
Schritt 4 anmelden. Bei der ersten Anmeldung fragt Keycloak nach E-Mail-Adresse, Vorname und
Nachname. Die E-Mail-Adresse wird nicht überprüft.

### Weitere Benutzer anlegen

1. **http://keycloak.localhost** öffnen und als `admin` anmelden.
2. Oben links im Auswahlmenü den Realm **Wilma** auswählen.
3. **Users** → **Add user**, Benutzernamen eingeben (optional auch E-Mail, Vor-
   und Nachname) → **Create**.
4. Reiter **Credentials** → **Set password**, Passwort zweimal eingeben,
   **Temporary** ausschalten → **Save**.

Alle Benutzer arbeiten in derselben Wilma-Instanz und sehen dieselben Daten.
Änderungen anderer Benutzer erscheinen erst nach dem Neuladen der Seite (F5).

## 6. Wilma beenden und starten

Wilma läuft, solange Docker Desktop läuft.

Zum Beenden von Wilma: Rechtsklick auf das Docker-Symbol in der
Taskleiste → **Quit Docker Desktop**.

Zum Starten von Wilma: Docker Desktop öffnen, ein bis zwei
Minuten warten, **http://localhost** öffnen. Die Daten bleiben erhalten.

## Wilma entfernen

Löscht Wilma mit allen eingegebenen Daten:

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

Docker Desktop und Ubuntu lassen sich danach über die Windows-Einstellungen
deinstallieren.

## Fehlerbehebung

| Problem | Lösung |
|---|---|
| `wsl --install` meldet einen Fehler zur Virtualisierung | Virtualisierung im BIOS einschalten lassen (IT fragen). |
| `Der Befehl "sudo" ist entweder falsch geschrieben oder konnte nicht gefunden werden` o. Ä. | Der Befehl wurde in PowerShell oder cmd eingegeben. Stattdessen das Ubuntu-Fenster öffnen. |
| `The command 'docker' could not be found` | WSL-Integration in Docker Desktop einschalten (Schritt 2.3), Ubuntu-Fenster neu öffnen. |
| `docker daemon not reachable` | Docker Desktop starten und auf **Engine running** warten. |
| `destination path 'bootstrap' already exists` oder `container name "/wilma-..." is already in use` | Frühere Installation wie unter „Wilma entfernen" löschen und Schritt 4 wiederholen. |
| Installation sehr langsam | Befehl aus Schritt 4 unverändert verwenden. `cd ~` sorgt dafür, dass im Linux-Dateisystem statt auf dem Windows-Laufwerk installiert wird. |
| `http://localhost` nicht erreichbar | Ein bis zwei Minuten warten und neu laden. |