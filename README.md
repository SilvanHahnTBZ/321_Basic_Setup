# Service 1 – Hello-World-Service

Dieser Service stellt einen einfachen Hello-World-Endpoint bereit. Zusätzlich ruft er regelmäßig die `/hello`-Endpoints von Service 2 und Service 3 auf und schreibt deren Antworten in das Log. Ein nicht erreichbarer Fremdservice bringt Service 1 nicht zum Absturz.

## Voraussetzungen

- Node.js 18 oder neuer (empfohlen: aktuelle LTS-Version)

Es werden keine externen Pakete benötigt. Nach dem Klonen ist deshalb kein `npm install` notwendig.

## Installation

```powershell
git clone https://github.com/SilvanHahnTBZ/321_Basic_Setup.git
cd 321_Basic_Setup
```

## Konfiguration

| Environment Variable | Standardwert | Bedeutung |
|---|---|---|
| `SERVICE_2_URL` | `http://localhost:8082` | Basis-URL von Service 2 |
| `SERVICE_3_URL` | `http://localhost:8083` | Basis-URL von Service 3 |
| `POLL_INTERVAL_SECONDS` | `5` | Abstand zwischen Polling-Runden in Sekunden |
| `PORT` | `8081` | Port von Service 1 |

Beispiel für PowerShell:

```powershell
$env:SERVICE_2_URL = "http://localhost:8082"
$env:SERVICE_3_URL = "http://localhost:8083"
$env:POLL_INTERVAL_SECONDS = "5"
$env:PORT = "8081"
```

Die Werte gelten im aktuellen PowerShell-Fenster. Ein abschließender Schrägstrich in einer Service-URL ist erlaubt.

## Service starten

```powershell
node service.js
```

Service 1 läuft standardmäßig auf Port `8081`.

## Endpoint testen

Der Service bietet diesen Endpoint an:

```text
GET /hello
```

Test mit curl:

```powershell
curl.exe http://localhost:8081/hello
```

Erwartete Antwort:

```text
Hello
```

## Kommunikation mit Service 2 und Service 3

Direkt nach dem Start und danach alle `POLL_INTERVAL_SECONDS` ruft Service 1 nacheinander folgende URLs auf:

```text
<SERVICE_2_URL>/hello
<SERVICE_3_URL>/hello
```

Bei Erfolg erscheinen beispielsweise diese Meldungen:

```text
[poll] Service 2 (http://localhost:8082/hello) returned HTTP 200: Hello
[poll] Service 3 (http://localhost:8083/hello) returned HTTP 200: Hello
```

Ist ein Service nicht erreichbar, wird stattdessen ein verständlicher Fehler geloggt:

```text
[poll] Service 2 (http://localhost:8082/hello) is not reachable: fetch failed
```

Das Polling läuft danach weiter und `GET /hello` von Service 1 bleibt erreichbar.

## Tests ausführen

```powershell
node --test
```

Auch die Tests verwenden nur Funktionen, die in Node.js enthalten sind.

## Alle drei Services gemeinsam starten

Das Skript `start-all.ps1` kann alle drei Repositories vorbereiten und die Services mit der richtigen Konfiguration starten.

Zusätzliche Voraussetzungen:

- Git
- Node.js und npm
- Python 3 für Service 2

Start in PowerShell aus dem Repository von Service 1:

```powershell
powershell -ExecutionPolicy Bypass -File .\start-all.ps1
```

Optional kann das Polling-Intervall geändert werden:

```powershell
powershell -ExecutionPolicy Bypass -File .\start-all.ps1 -PollIntervalSeconds 2
```

Beim ersten Lauf werden die anderen Repositories automatisch nach `.local-services/service-2` und `.local-services/service-3` geklont. Bei späteren Läufen werden sie mit `git pull --ff-only` aktualisiert. Danach installiert das Skript die Abhängigkeiten von Service 3.

Jeder Service wird in einem eigenen PowerShell-Fenster geöffnet:

- Service 1 auf Port `8081`
- Service 2 auf Port `8082`
- Service 3 auf Port `8083`

Die getrennten Fenster zeigen die Polling-Logs der jeweiligen Services. Die Services können mit `Ctrl+C` im jeweiligen Fenster oder durch Schließen des Fensters beendet werden.

Nach dem Start prüft das Skript automatisch alle drei `/hello`-Endpoints. Der Test kann auch separat ausgeführt werden:

```powershell
powershell -ExecutionPolicy Bypass -File .\test-all.ps1
```

Eine erfolgreiche Prüfung sieht so aus:

```text
[OK]   Service 1: HTTP 200: Hello
[OK]   Service 2: HTTP 200: Hello
[OK]   Service 3: HTTP 200: Hello
```

Fehlt Python 3 oder ein anderes benötigtes Werkzeug, stoppt `start-all.ps1` vor dem Klonen und Starten mit einer verständlichen Fehlermeldung. Das Skript installiert keine systemweiten Programme.
