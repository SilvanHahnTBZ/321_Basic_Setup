# Hello-World-Service Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Einen eigenständig startbaren HTTP-Service bauen, der `GET /hello` bereitstellt und die Hello-Endpunkte von Service 2 und Service 3 fehlertolerant pollt.

**Architecture:** Eine einzelne Node.js-Anwendung nutzt das eingebaute `http`-Modul für eingehende Requests und einen asynchronen Timer für ausgehendes Polling. Konfiguration wird beim Start aus Environment Variables gelesen; Polling-Fehler werden pro Ziel abgefangen und geloggt.

**Tech Stack:** Node.js 24, ausschließlich eingebaute Module (`node:http`, `node:test`, globale `fetch`-API)

---

## Dateistruktur

- `service.js`: Konfiguration, Request-Handler, Polling und Programmeinstieg.
- `test/service.test.js`: Automatisierte Unit- und HTTP-Integrationstests.
- `README.md`: Installation, Konfiguration, Start, Test und Log-Erklärung.
- `.gitignore`: Lokale Python-Artefakte und IDE-Dateien ausschließen.

### Task 1: HTTP-Endpoint

**Files:**
- Create: `service.js`
- Create: `test/service.test.js`

- [ ] **Step 1: Failing Test für `/hello` und unbekannte Pfade schreiben**

Die Tests starten `createServer()` auf einem freien Port, rufen `/hello` und `/missing` mit `fetch` auf und erwarten `200`/`Hello` beziehungsweise `404`.

- [ ] **Step 2: RED verifizieren**

Run: `node --test --test-name-pattern="HTTP" test/service.test.js`
Expected: Fehler beim Import von `service.js`, weil die Anwendung noch fehlt.

- [ ] **Step 3: Minimalen Handler implementieren**

`createServer()` liefert für `GET /hello` Status 200, `text/plain; charset=utf-8`, korrekte Content-Length und `Hello`; alle anderen Pfade erhalten Status 404.

- [ ] **Step 4: GREEN verifizieren**

Run: `node --test --test-name-pattern="HTTP" test/service.test.js`
Expected: 2 Tests, alle `OK`.

### Task 2: Konfiguration

**Files:**
- Modify: `service.js`
- Modify: `test/service.test.js`

- [ ] **Step 1: Failing Tests für Standardwerte, Environment Variables und Validierung schreiben**

Die Tests rufen `load_config(env)` mit `{}`, gültigen eigenen Werten sowie ungültigen Ports und Intervallen auf. Erwartet wird eine `Config`-Instanz beziehungsweise `ValueError` mit dem Namen der fehlerhaften Variable.

- [ ] **Step 2: RED verifizieren**

Run: `node --test --test-name-pattern="configuration" test/service.test.js`
Expected: Fehler, weil `Config` und `load_config` fehlen.

- [ ] **Step 3: Minimale Konfiguration implementieren**

`loadConfig(env)` liefert ein eingefrorenes Objekt mit `service2Url`, `service3Url`, `pollIntervalSeconds` und `port`. Die Funktion liest Defaults, entfernt abschließende `/`, parst Zahlen und validiert Intervall `> 0`, Port `1..65535` sowie gültige HTTP(S)-URLs.

- [ ] **Step 4: GREEN verifizieren**

Run: `node --test --test-name-pattern="configuration" test/service.test.js`
Expected: alle Konfigurationstests `OK`.

### Task 3: Fehlertolerantes Polling

**Files:**
- Modify: `service.js`
- Modify: `test/service.test.js`

- [ ] **Step 1: Failing Tests für Erfolg und Fehlerisolation schreiben**

Ein lokaler Testserver liefert `Hello from peer`. `poll_service(name, base_url)` muss die angehängte URL `/hello` aufrufen und eine Erfolgsmeldung loggen. Ein Aufruf gegen einen nicht erreichbaren lokalen Port muss eine Fehlermeldung loggen, ohne eine Exception weiterzugeben. `poll_all` wird mit einer injizierten Poll-Funktion getestet und muss beide Ziele auch dann aufrufen, wenn das erste Ziel eine Exception auslöst.

- [ ] **Step 2: RED verifizieren**

Run: `node --test --test-name-pattern="poll" test/service.test.js`
Expected: Fehler, weil Polling-Funktionen fehlen.

- [ ] **Step 3: Minimales Polling implementieren**

`pollService` verwendet `fetch` mit `AbortSignal.timeout(3000)`, liest Text und loggt Servicename, Status und Response. HTTP- und Netzwerkfehler werden sinnvoll geloggt. `pollAll` kapselt jeden Zielaufruf separat. `startPolling` pollt sofort und plant weitere Runden mit `setInterval`.

- [ ] **Step 4: GREEN verifizieren**

Run: `node --test --test-name-pattern="poll" test/service.test.js`
Expected: alle Polling-Tests `OK`.

### Task 4: Startbarer Service und Dokumentation

**Files:**
- Modify: `service.js`
- Modify: `README.md`
- Create: `.gitignore`

- [ ] **Step 1: Programmeinstieg vervollständigen**

`main()` liest die Konfiguration, startet Polling und HTTP-Server. Ungültige Konfiguration wird verständlich geloggt und führt zu Exit-Code 1; `SIGINT` und `SIGTERM` beenden Timer und Server sauber.

- [ ] **Step 2: README und `.gitignore` erstellen**

README dokumentiert Beschreibung, Node.js-Voraussetzung, Installation ohne Drittanbieterpakete, PowerShell-Konfiguration, Start mit `node service.js`, Port 8081, `GET /hello`, `curl.exe http://localhost:8081/hello`, Polling-Ablauf und Beispiel-Logs. `.gitignore` enthält `.idea/`, `node_modules/` und Logdateien.

- [ ] **Step 3: Gesamte Testsuite ausführen**

Run: `node --test`
Expected: alle Tests `OK`, Exit-Code 0.

- [ ] **Step 4: Syntax prüfen**

Run: `node --check service.js`
Expected: Exit-Code 0 ohne Ausgabe.

- [ ] **Step 5: Manuellen Smoke-Test durchführen**

Service mit kurzem Polling-Intervall starten, `/hello` per HTTP abrufen und prüfen, dass `Hello` zurückkommt sowie Fehler für die nicht gestarteten Services 2 und 3 geloggt werden, während `/hello` weiter erreichbar bleibt.
