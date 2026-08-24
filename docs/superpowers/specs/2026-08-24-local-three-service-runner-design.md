# Design: Lokaler Drei-Service-Runner

## Ziel

Zwei PowerShell-Skripte vereinfachen das lokale Starten und Prüfen aller drei M321-Services. Die Fremdrepositories werden ausschließlich in einem ignorierten lokalen Ordner abgelegt; produktiver Code der anderen Teams wird nicht verändert.

## Dateien

- `start-all.ps1` prüft Voraussetzungen, klont oder aktualisiert Service 2 und Service 3, installiert nötige Abhängigkeiten und startet alle drei Services.
- `test-all.ps1` ruft die drei `/hello`-Endpoints auf und meldet pro Service Erfolg oder Fehler.
- `.gitignore` ignoriert `.local-services/`, damit geklonte Fremdrepositories nie versehentlich committed werden.
- `README.md` dokumentiert Verwendung, Voraussetzungen und Beenden der Prozesse.

## Voraussetzungen und Vorbereitung

`start-all.ps1` prüft `git`, `node`, `npm` und einen verfügbaren Python-3-Befehl (`python`, `python3` oder `py -3`). Fehlt eine Voraussetzung, beendet sich das Skript vor dem Start mit einer verständlichen Meldung. Es installiert keine systemweite Software.

Service 2 wird nach `.local-services/service-2` und Service 3 nach `.local-services/service-3` geklont. Existiert ein Ziel bereits als Git-Repository, führt das Skript `git pull --ff-only` aus. Existiert dort ein anderer Ordner, stoppt es, damit keine lokalen Daten überschrieben werden. Für Service 3 wird `npm install` ausgeführt.

## Startverhalten

Jeder Service wird mit den vereinbarten Werten gestartet:

- Service 1: Port 8081; pollt `http://localhost:8082` und `http://localhost:8083`
- Service 2: Port 8082; pollt `http://localhost:8081` und `http://localhost:8083`
- Service 3: Port 8083; pollt `http://localhost:8081` und `http://localhost:8082`
- Polling-Intervall für alle Services: standardmäßig 5 Sekunden

Die Prozesse öffnen sich in drei sichtbaren PowerShell-Fenstern. Dadurch bleiben Logs getrennt und können während des Schulauftrags direkt beobachtet werden. Das Startskript wartet nach dem Start kurz und führt anschließend `test-all.ps1` aus.

## Endpoint-Test

`test-all.ps1` ruft Service 1, Service 2 und Service 3 nacheinander mit einem begrenzten Timeout auf. Erfolg erfordert HTTP-Status 200 und den exakten Body `Hello`. Das Skript zeigt eine kompakte Ergebniszeile pro Service und liefert Exit-Code 1, sobald mindestens ein Service fehlschlägt.

## Fehlerbehandlung und Sicherheit

- Vorhandene Nicht-Git-Ordner werden nicht überschrieben.
- Fehlende Werkzeuge und Clone-, Pull- oder Installationsfehler stoppen die Vorbereitung.
- Startprozesse werden nur nach erfolgreicher Vorbereitung erzeugt.
- Das Skript umgeht keine Systemberechtigungen und installiert Python nicht automatisch.
- Die drei Servicefenster werden vom Benutzer mit `Ctrl+C` oder durch Schließen beendet.

## Tests

Die Skriptlogik wird soweit möglich ohne Prozessstarts getestet: Werkzeugerkennung, Pfadprüfung und Endpoint-Auswertung. Zusätzlich werden PowerShell-Syntaxprüfung und ein Integrationstest mit drei lokalen Testservern auf freien Testports ausgeführt. Da Python derzeit fehlt, kann der echte Service-2-Prozess erst nach dessen Installation gestartet werden.
