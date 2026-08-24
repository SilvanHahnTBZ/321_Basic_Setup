# Local Three-Service Runner Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** PowerShell-Skripte bereitstellen, die alle drei Repositories vorbereiten, mit korrekter Konfiguration starten und ihre `/hello`-Endpoints prüfen.

**Architecture:** `start-all.ps1` kapselt Voraussetzungsprüfung, sichere Repository-Vorbereitung und Prozessstart in testbaren Funktionen. `test-all.ps1` kapselt die Endpoint-Prüfung; ein eigenständiges PowerShell-Testskript prüft Funktionen mit temporären Ressourcen ohne fremde Repositories zu verändern.

**Tech Stack:** Windows PowerShell 5.1+, Git, Node.js/npm, Python 3, `Invoke-WebRequest`

---

### Task 1: Endpoint-Testskript

**Files:**
- Create: `test-all.ps1`
- Create: `test/scripts.test.ps1`

- [ ] **Step 1: Failing Tests schreiben**

Tests dot-sourcen `test-all.ps1`, starten lokale HTTP-Testserver und prüfen, dass `Test-HelloEndpoint` nur Status 200 mit exaktem Body `Hello` akzeptiert und Fehler als Ergebnis zurückgibt.

- [ ] **Step 2: RED verifizieren**

Run: `powershell -NoProfile -ExecutionPolicy Bypass -File test/scripts.test.ps1`
Expected: FAIL, weil `test-all.ps1` und `Test-HelloEndpoint` fehlen.

- [ ] **Step 3: Minimale Implementierung erstellen**

`Test-HelloEndpoint` verwendet `Invoke-WebRequest` mit Timeout, gibt ein Objekt mit `Name`, `Success` und `Message` zurück und wirft Netzwerkfehler nicht weiter. Der Programmeinstieg prüft Ports 8081 bis 8083 und setzt bei Fehlern Exit-Code 1.

- [ ] **Step 4: GREEN verifizieren**

Run: `powershell -NoProfile -ExecutionPolicy Bypass -File test/scripts.test.ps1`
Expected: alle Skripttests PASS.

### Task 2: Startskript

**Files:**
- Create: `start-all.ps1`
- Modify: `test/scripts.test.ps1`

- [ ] **Step 1: Failing Tests für Voraussetzungs- und Pfadlogik schreiben**

Tests prüfen die Befehlserkennung, Python-Auswahl, unveränderte Behandlung bestehender Nicht-Git-Ordner und die erwarteten Repository-URLs und Zielpfade.

- [ ] **Step 2: RED verifizieren**

Run: `powershell -NoProfile -ExecutionPolicy Bypass -File test/scripts.test.ps1`
Expected: FAIL, weil die Startfunktionen fehlen.

- [ ] **Step 3: Startskript implementieren**

Das Skript validiert Werkzeuge, klont oder aktualisiert beide Fremdrepositories unter `.local-services`, führt `npm install` für Service 3 aus, startet drei sichtbare PowerShell-Fenster mit den vereinbarten Environment Variables und ruft danach `test-all.ps1` auf. Bei Dot-Sourcing wird nur die Funktionsdefinition geladen.

- [ ] **Step 4: GREEN verifizieren**

Run: `powershell -NoProfile -ExecutionPolicy Bypass -File test/scripts.test.ps1`
Expected: alle Skripttests PASS.

### Task 3: Dokumentation und Abschluss

**Files:**
- Modify: `.gitignore`
- Modify: `README.md`

- [ ] **Step 1: Dokumentation ergänzen**

`.local-services/` wird ignoriert. README erklärt Python-Voraussetzung, `powershell -ExecutionPolicy Bypass -File .\start-all.ps1`, getrennte Fenster, automatischen Endpoint-Test und `test-all.ps1`.

- [ ] **Step 2: Alle Prüfungen ausführen**

Run: `powershell -NoProfile -ExecutionPolicy Bypass -File test/scripts.test.ps1`, `node --test`, PowerShell-Parserprüfung für beide Skripte und `git diff --check`.

- [ ] **Step 3: Begrenzten Integrationstest ausführen**

Wegen fehlendem Python wird geprüft, dass `start-all.ps1` frühzeitig mit einer verständlichen Python-Meldung stoppt und keine Serviceprozesse erzeugt. Der vollständige Drei-Service-Lauf wird nach Installation von Python mit demselben Startbefehl möglich.
