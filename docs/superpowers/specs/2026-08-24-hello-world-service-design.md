# Design: Hello-World-Service

## Ziel

Service 1 läuft eigenständig, beantwortet `GET /hello` mit dem Text `Hello` und fragt regelmäßig dieselben Endpoints von Service 2 und Service 3 ab. Nicht erreichbare Fremdservices werden als Fehler geloggt, ohne Service 1 zu beenden.

## Technologie

Der Service wird mit Node.js und ausschließlich mit eingebauten Modulen umgesetzt. Das bisher praktisch leere Repository gibt keine bestehende Technologie vor; Node.js ist in der Entwicklungsumgebung bereits verfügbar. Eingebaute Module halten Installation und Betrieb einfach und vermeiden externe Abhängigkeiten.

## Architektur und Komponenten

- `service.js` enthält den HTTP-Server, die Konfigurationsauswertung und das Polling.
- Ein Node.js-HTTP-Server lauscht standardmäßig auf Port `8081`.
- Der Request-Handler liefert ausschließlich für `GET /hello` den Status `200`, Content-Type `text/plain; charset=utf-8` und den Body `Hello`. Andere Pfade liefern `404`.
- Ein asynchroner Timer pollt Service 2 und Service 3. Der HTTP-Server bleibt unabhängig von Fehlern im Polling verfügbar.
- Die Tests verwenden `node:test` und benötigen ebenfalls keine Pakete von Drittanbietern.

## Konfiguration

Folgende Environment Variables werden beim Start gelesen:

- `SERVICE_2_URL`, Standardwert `http://localhost:8082`
- `SERVICE_3_URL`, Standardwert `http://localhost:8083`
- `POLL_INTERVAL_SECONDS`, Standardwert `5`; muss größer als null sein
- `PORT`, Standardwert `8081`; muss eine gültige Portnummer von 1 bis 65535 sein

Abschließende Schrägstriche in Service-URLs werden entfernt, bevor `/hello` angehängt wird. Dadurch funktionieren beispielsweise sowohl `http://localhost:8082` als auch `http://localhost:8082/`.

## Datenfluss

Nach dem Start beginnt eine Polling-Runde. Für jeden der beiden konfigurierten Fremdservices ruft der Service `<Basis-URL>/hello` mit einem begrenzten Timeout auf. Ein Timer wiederholt den Ablauf im konfigurierten Intervall.

Eine erfolgreiche Antwort wird mit Servicename, URL, HTTP-Status und Response-Text geloggt. HTTP-Fehler, Verbindungsfehler und Timeouts werden mit Servicename und Ursache geloggt. Jeder Aufruf wird separat behandelt, sodass ein Fehler bei Service 2 den Aufruf von Service 3 nicht verhindert und keine Ausnahme den Hauptserver beendet.

## Tests

Automatisierte Tests decken folgende Anforderungen ab:

- `/hello` antwortet mit Status `200` und exakt `Hello`.
- Unbekannte Pfade antworten mit `404`.
- Der Poller bildet die `/hello`-URL korrekt und loggt erfolgreiche Antworten.
- Netzwerk- und HTTP-Fehler werden geloggt und nicht weitergeworfen.
- Konfigurationswerte und Standardwerte werden korrekt gelesen; ungültiges Intervall oder ungültiger Port führen beim Start zu einer verständlichen Fehlermeldung.

Zusätzlich wird der gestartete Service manuell mit einem HTTP-Aufruf geprüft.

## Dokumentation

Die `README.md` erklärt Zweck, Voraussetzungen, Installation, Startbefehl, Port, Endpoint, Environment Variables, einen `curl`-Test und die Kommunikation mit Service 2 und Service 3. Beispiele für Node.js und PowerShell werden angegeben.

## Nicht enthalten

Containerisierung, Persistenz, Authentifizierung, Retry-Backoff und zusätzliche Frameworks sind für diesen einfachen Schulauftrag nicht erforderlich.
