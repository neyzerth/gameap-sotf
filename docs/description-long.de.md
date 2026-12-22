# Sons of the Forest — dedizierter Server für GameAP

> Dedizierter Server für **Sons of the Forest** (Steam-App **2465200**, Tool „Sons Of
> The Forest Dedicated Server“). Der Build existiert nur für Windows, daher läuft er
> unter Linux über **Wine + Xvfb**; unter Windows nativ. Importiere die YAML in GameAP
> (*Admin → Games → Import*) und erstelle einen Server.

## Was diese Vorlage bietet

- **Installation funktioniert nativ**: Das Panel installiert App 2465200 mit seinem
  regulären SteamCMD-Befehl auch unter Linux (Steam veröffentlicht dafür nur ein
  Windows-Depot, aber SteamCMD lädt es unter Linux ohne Plattform-Zwang herunter —
  verifiziert: *„Success! App '2465200' fully installed“*, 3.3 GB).
- **Alle Ports sind konfigurierbar**: `port` (Spiel), `query_port` und die
  BlobSync-Port-Variable.
- **Variablen**: Servername, maximale Spielerzahl (1–8), Passwort, Spielmodus,
  Speicher-Slot, Speicher-Modus, BlobSync-Port, „Netzwerk-Test überspringen“,
  **Autosave-Intervall** und die vom Binary genutzte Steamworks-App-ID.
- **Keine zusätzlichen Dateien nötig**: Der Linux-Startbefehl ist eigenständig
  (`xvfb-run` + `wine`), sodass die Konfiguration nach dem Import sofort funktioniert.
  Im Repo liegt auch eine Variante mit Wrapper-Skript ([`start.sh`](https://raw.githubusercontent.com/neyzerth/gameap-sotf/main/start.sh)), beschrieben in der
  README.

## Voraussetzungen

| Plattform | Voraussetzung |
|---|---|
| Linux-Knoten | `wine` und `xvfb` installiert (`sudo apt install -y wine xvfb` auf Debian/Ubuntu). Getestet wurde Wine 11.23 staging; ein portabler Build funktioniert ebenfalls über `WINE_BIN`. |
| Windows-Knoten | Nichts zusätzlich — das Bundle startet `SonsOfTheForestDS.exe` direkt. |

## Ports (alle UDP)

| Port | Zweck | Hinweise |
|---|---|---|
| Spiel-Port (`port`) | Gameplay | Den Spieler in *Direct connect* / Steam-Favoriten verwenden. |
| Query-Port (`query_port`) | Steam-Serverbrowser & LAN | **27015 verwenden** (oder 27016): Der LAN-Browser des Spiels scannt nur feste Ports (27015–27020, 26900–26905, 4242, 27215). Mit jedem anderen Port bleibt der LAN-Tab leer. |
| BlobSync-Port (`blobsync_port`, Standard **5562**) | Blob-Sync | Standard des Spiels ist 9700; 5562 liegt im Bereich, den viele Firewall-Setups bereits öffnen (5500–5599). |

> Das Panel speichert `query_port`, hat aber **keinen Query-Dienst** für dieses Spiel
> (im Panel-Quellcode verifiziert): Die Spieler-Spalte bleibt leer, obwohl der
> QueryPort echte A2S_INFO antwortet. Das ist kein Fehler.

## Bekannte Einschränkungen (gemessen, nicht geraten)

- **Nur Autosave**: Das Spiel speichert alle `SaveInterval` Sekunden (Standard 600,
  diese Vorlage: **120**) und speichert **nicht beim Herunterfahren**. Ein Stopp
  verliert alles seit der letzten `Autosave complete`-Zeile in der Konsole. Stoppe
  direkt nach dieser Zeile. Befehle in der Prozesskonsole (`/save`, `/shutdown`) tun
  nichts — es sind Ingame-Konsolenbefehle (`cheatstick` + F1 als Owner/Admin), und
  dieses Spiel hat kein RCON.
- **Ein Spielerprofil in der Welt**: Eine dedizierte Welt trägt ein einziges
  Charakterprofil (Inventar/Zustand/Kleidung/Rüstung) — das des Koop-Hosts. Der erste
  beigetretene Spieler erbt es; alle anderen starten frisch. Charaktere der Gäste reisen
  **nicht** mit dem Welt-Speicherstand; die Daten jedes Gastes liegen auf dessen eigenem
  PC.
- **Spielmodus & Custom-Settings nur bei Welterstellung**: Das Ändern von `gamemode`
  (oder `CustomGameModeSettings` wie `GameSetting.Multiplayer.Cheats`) in einem
  bestehenden Speicherstand tut nichts. Starte einen neuen Slot, um sie anzuwenden.
- **Netzwerk-Test**: `SkipNetworkAccessibilityTest` hinter NAT/Zerotier aktiviert
  lassen (`skip_net_test=true`) — sonst verweigert der Selbsttest den Start, obwohl
  Spieler verbinden können.
- **„Game server not found“** bei Direct connect ist meist Namensauflösung, nicht der
  Server: Mit `SkipNetworkAccessibilityTest` registriert sich der Server mit seiner
  **öffentlichen IP**, und der Direct-Dialog sendet keine Pakete an die eingegebene
  Adresse. Verwende den Serverbrowser / Favoriten oder ZeroTier/LAN mit dem in LAN
  sichtbaren Port (27015).
- **Race bei heißem Neustart**: Ein Neustart, während die anonyme Steam-Sitzung noch
  belegt ist, looped auf `Callback dispatcher is not initialized` — 1–2 Minuten warten
  und erneut starten.
- **Kein RCON, keine Spielerliste im Panel** — Verwaltung über `ownerswhitelist.txt`
  (eine SteamID64 pro Zeile, beim Start gelesen) und das Ingame-Pausenmenü.

## Repo

[`neyzerth/gameap-sotf`](https://github.com/neyzerth/gameap-sotf) — YAML,
Wrapper-Skript und diese Dokumentation. Die YAML ist das importierbare Artefakt; das
Skript ist ein alternativer Launcher für Setups, die einen Wrapper bevorzugen.
