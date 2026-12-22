# Dokumentation — Dedizierter Server für Sons of the Forest (GameAP)

> Betriebliche Hinweise zur Konfiguration, veröffentlicht unter
> [`neyzerth/gameap-sotf`](https://github.com/neyzerth/gameap-sotf). Auf diesem Host
> gemessen; wo ein Verhalten nicht bewiesen ist, ist es als solches markiert.

## 1. Installation & Erstellung

1. **Admin → Games → Import** → `sons-of-the-forest.gameap.yaml` hochladen.
   Ergebnis: Spiel `sotf`, ein Mod `Default`, 10 Variablen.
2. **Admin → Game servers → Create**: Spiel *Sons of the Forest*, Mod *Default*,
   **Install files: YES**. SteamCMD installiert App 2465200 (~3.3 GB) mit dem regulären
   Panel-Befehl — ohne Plattform-Zwang.
3. Ports (alle **UDP**):

   | Panel-Feld | Wert |
   |---|---|
   | Server port (Spiel-Port) | Spiel-Port nach Wahl |
   | Query port | **27015** (oder 27016) — Pflicht für LAN-Sichtbarkeit (siehe §4) |
   | var `blobsync_port` | `5562` (Vorlagen-Standard; Spiel-Standard ist 9700) |

4. Variablen: `hostname`, `maxplayers` (1–8), `password`, `gamemode`, `save_slot`,
   `save_mode`, `skip_net_test` (auf `true` lassen), `save_interval` (Standard `120`),
   `steam_app_id` (auf `1326470` lassen).
5. **Start**. Der erste Start dauert 2–4 Min (Wine-Präfix-Erstellung +
   Konfigurationsgenerierung) und kann *Please restart the server* ausgeben; der
   zweite Start lädt die Welt.

> Alternativer Launcher: das Wrapper-Skript `start.sh` im Repo — herunterladen: https://raw.githubusercontent.com/neyzerth/gameap-sotf/main/start.sh — (richtet Wine/Xvfb ein,
> Präfix im Server-Verzeichnis, Env `SteamAppId`/`SteamGameId`, `steam_appid.txt`). Der
> Linux-Befehl der veröffentlichten YAML ist eigenständig und braucht es nicht; das
> Skript ist für alle, die es bevorzugen. Wenn du es nutzt, lade es in die
> Server-Verzeichniswurzel und `chmod 755`.

## 2. Voraussetzungen auf dem Knoten

```bash
# Debian/Ubuntu
sudo apt install -y wine xvfb
```

- Wine 11.23 staging wurde verifiziert. Wine 9.0 von Ubuntu wurde **nicht** getestet.
- Portable Alternative (ohne apt): die Wine-Builds von Kron4ek
  (`wine-11.23-staging-amd64.tar.xz`); `WINE_BIN` auf deren `wine`-Binary zeigen und
  sicherstellen, dass Xvfb/Xauth verfügbar sind (`apt-get download … && dpkg -x`
  funktioniert ohne Root).
- Wenn der Boot über `msvcp140`/`vcruntime140` klagt:
  `WINEPREFIX=<server-dir>/.wine winetricks -q vcrun2022`.

## 3. Wie sich der Prozess verhält

- Die Binary ist `SonsOfTheForestDS.exe`; der Unity-Player braucht auch headless ein
  X-Display, daher Xvfb. `-nographics` erfordert trotzdem X.
- **Pflicht-Env**: `SteamAppId`/`SteamGameId` = **1326470** (das *Spiel*, nicht das
  DS-Tool 2465200) und eine `steam_appid.txt` mit dieser Nummer im Server-Verzeichnis —
  genau das, was die offizielle `StartSOTFDedicated.bat` tut. Die Vorlage liefert es
  über die Variable `steam_app_id` (der Daemon exportiert jede Variable als
  Umgebungsvariable).
- `-userdatapath ./config` konzentriert den Zustand in `config/`:
  `dedicatedserver.cfg`, `ownerswhitelist.txt`, `SonsGameSettings.cfg`, `Saves/`,
  `logs/`. Ein Backup von `config/` (Server gestoppt) ist ein vollständiges
  Welt-Backup.
- Die Kommandozeilen-Flags gewinnen gegen `dedicatedserver.cfg` — das Bearbeiten der
  Datei zählt nur für Schlüssel, die **keine** Flags sind (`LanOnly`,
  `CustomGameModeSettings`, …), und diese bleiben bestehen.
- Der erste Boot erstellt die Konfiguration mit Defaults und beendet sich mit der
  Bitte um einen Neustart; der zweite Boot lädt die Welt (~2 Min bis
  `Dedicated server loaded.`).
- Speicher: Der Unity-Prozess nutzt ~4 GB RSS auf llvmpipe (Software-Rendering); mit
  echter GPU wäre es weniger.

## 4. Beitreten & Erkennung

- **Der LAN-Tab scannt nur feste Ports.** Mit tcpdump auf dem Client gemessen: Das
  Öffnen von Multiplayer → Join → LAN sendet eine 25-Byte-Abfrage an
  `255.255.255.255` auf **27015–27020, 26900–26905, 4242, 27215**. Wenn der QueryPort
  außerhalb dieser Liste liegt, bleibt der LAN-Tab leer, obwohl der Server auf seinem
  Port A2S beantwortet. Fix: QueryPort **27015** (oder 27016).
- **Der Server registriert sich mit seiner öffentlichen IP.** Mit
  `SkipNetworkAccessibilityTest=true` erscheint der Server trotzdem in der
  Steam-Liste, und `ISteamApps::GetServersAtAddress` liefert
  `publicIP:queryPort` + `gameport`. Der Direct-Connect-Dialog sendet **keine** Pakete
  an die eingegebene Adresse — er löst gegen dieses Verzeichnis auf, und der GamePort
  beantwortet kein A2S (nur der QueryPort). Daher „Game server not found“ für eine
  private IP (ZeroTier/LAN) bei gesundem Server, wenn der Router kein NAT-Loopback/
  Hairpin oder Port-Forwarding zur öffentlichen IP hat.
- **`LanOnly: true`** fügt dem Steam-Listing ein `LanOnly`-Tag hinzu und bricht
  Connect aus Favoriten; auf `false` lassen, außer du willst wirklich nur LAN.
- **Query-Check ohne Zugangsdaten**:
  `curl 'https://api.steampowered.com/ISteamApps/GetServersAtAddress/v0001/?addr=<publicIP>:<queryport>&format=json'`
  — listet den Server mit seinen `gamedata` (Spielmodus, `LanOnly`, …).
- **Firewall auf dem Host**: Das Öffnen des Routers reicht nicht — UFW (oder deine
  Firewall) muss die UDP-Ports auch auf dem Host erlauben. Mit eingerichtetem Forward
  werden Pakete, die am WAN-Interface ankommen, sonst lokal verworfen.
- Eine LAN-Broadcast-Abfrage durchquert nie ein VPN (ZeroTier): Remote-Freunde brauchen
  Forwarding (oder eine öffentliche IP) — NAT-Traversal gibt es im Spiel selbst nicht.
- Client und Server müssen dieselbe **Build-Version** melden (das Listing zeigt z.B.
  `0.11.3.0.0`); `SkipNetworkAccessibilityTest` behebt keine Versionsabweichung.
- Viele Netzadapter auf dem Client (Docker-Bridges, Tailscale, ZeroTier, mehrere
  NICs) können Steam den falschen Adapter für die LAN-Erkennung wählen lassen; in
  diesem Fall ist das vorübergehende Deaktivieren der anderen Adapter der
  dokumentierte Workaround.

## 5. Speichern & stoppen ohne Fortschrittsverlust

- Das Spiel **speichert nicht beim Herunterfahren** und hat keinen stdin-Befehl, um
  eines zu erzwingen (`/save` und `/shutdown` sind Ingame-Konsolenbefehle —
  `cheatstick` + F1, nur Owner/Admin — und dieses Spiel hat kein RCON). Live
  verifiziert: In die stdin-FIFO des Prozesses geschriebene Zeilen werden ignoriert.
- Es speichert alle `SaveInterval` Sekunden (Standard 600; Vorlage: **120**) und loggt
  `Autosave complete. Time: …`. Ein Stopp kehrt zum **letzten** Autosave zurück; alles
  danach geht verloren. Praktische Regel: **Stoppe direkt nach einer
  `Autosave complete`-Zeile** — bei 120 s beträgt der Worst Case ~2 Minuten.
- Dauerhafter Fix (Host-Ebene, nicht in dieser Vorlage): ein systemd-Drop-in
  `ExecStopPre`, der auf ein frisches `Autosave complete` im Log wartet, bevor der Stopp
  durchgelassen wird.
- `SaveMode: new` überschreibt den Slot bei jedem Start — nur verwenden, wenn du
  wirklich jedes Mal eine frische Welt willst.

## 6. Ein Charakterprofil pro Welt (und die der Gäste)

- Das `SaveData.zip` der Welt enthält **ein einziges** Spielerprofil
  (`PlayerInventorySaveData`, `PlayerStateSaveData`, `PlayerClothingSystemSaveData`,
  `PlayerArmourSystemSaveData`, `HotkeysSaveData`) und keine Charakterdaten pro
  SteamID (SteamIDs erscheinen nur in `MultiplayerPlayerRolesSaveData.json`, der
  Rollenliste).
- Dieses einzige Profil — der Charakter des Koop-Hosts in einem migrierten
  Speicherstand — erbt der **erste Spieler, der dem dedizierten Server beitritt**.
  Alle anderen starten mit einem neuen Charakter.
- Persönliche Daten der Gäste (Inventar, Position, Notizen) liegen auf dem **eigenen
  PC jedes Gastes** (`…\Saves\<SteamID64>\MultiplayerClient\` unter Windows; unter dem
  Proton-Präfix unter Linux) und reisen nie mit dem Welt-Speicherstand. Es gibt keinen
  unterstützten Weg, mehrere Charaktere in die dedizierte Welt zu fusionieren.
- Um mit *deinem* Charakter zu spielen: Server stoppen, Welt sichern, die fünf
  `Player*.json`-Einträge im `SaveData.zip` der Welt durch deine ersetzen (aus deinem
  Client-SaveData), Inhalt verifizieren, neu starten. Das tauscht das einzige
  Weltprofil aus — es erstellt keine Charaktere pro Spieler.

## 7. Eine vorhandene Welt importieren

Ein Server ist nur ein Verzeichnis; nur `config/` lohnt sich mitzubringen (das Binary
lädt das Panel erneut herunter).

Windows-Orte zum Suchen:

- Dediziert: `C:\Users\<user>\AppData\LocalLow\Endnight\SonsOfTheForestDS\`
  (oder wohin `-userdatapath` zeigt) →
  `Saves\DedicatedServer\Multiplayer\<slot>\`, `dedicatedserver.cfg`,
  `ownerswhitelist.txt`, `SonsGameSettings.cfg`.
- Koop-Host (nicht dediziert):
  `…\LocalLow\Endnight\SonsOfTheForest\Saves\<SteamID64>\Multiplayer\<slot>\` —
  kopiert nach `Saves/DedicatedServer/Multiplayer/<slot>` funktioniert es gleich.

Der Slot-Ordnername hat 10 Stellen (`0084564602` = `SaveSlot 84564602`); er enthält
`<Name>.name` (leere Datei; der Dateiname ist der sichtbare Name), `SaveData.zip` und
`SaveDataThumbnail.png`.

Vor dem ersten Start: `save_mode: continue` (nicht `new`), `gamemode` passend zum Modus
aus `GameSetupSaveData.json` des Speicherstands, Query-Port ≠ Spiel-Port und
`ownerswhitelist.txt` mit den SteamID64 der Admins (eine pro Zeile; `#` für
Kommentare).

## 8. Verwaltung

- **Owners**: SteamID64, eine pro Zeile, in `config/ownerswhitelist.txt`, beim Start
  gelesen. Sie erhalten das Ingame-Admin-Panel (Kick/Ban/Beförderung, Pausenmenü).
  Ohne Owners spielt sich der Server normal; du verlierst nur das Admin-Panel (und
  Cheats über die Konsole steuert die Welt-Einstellung, §9).
- **Kein RCON**, und das Panel hat keine Spielerliste für dieses Spiel (`query_port`
  wird nur gespeichert). Der QueryPort antwortet echte A2S_INFO, sodass externe
  Tools/Bots ihn abfragen können.
- Spieler-Beitritte/-Austritte sind im stdout-Log sichtbar (`Steam auth successful …
  username`, `Unregistering client …`) — das ist die Quelle, die ein Watcher (Bot/
  Plugin) lesen würde.

## 9. Cheats & Custom-Modus

- Cheats werden pro Welt aktiviert: `GameSetting.Multiplayer.Cheats: true`. Es ist
  **kein** Top-Level-Flag der cfg und gilt **alles oder nichts** — jeder verbundene
  Spieler kann die F1-Konsole öffnen (zuerst `cheatstick`), nicht nur Owners.
- `CustomGameModeSettings` in `dedicatedserver.cfg` wird **nur gelesen, wenn
  `GameMode` `custom` ist und ein neuer Speicherstand erstellt wird**. In einem
  bestehenden Speicherstand wird der Block ignoriert, unabhängig vom Modus. Um ihn zu
  nutzen: leerer Slot (oder `SaveMode: new`) + `gamemode: custom`.
- Dasselbe gilt für jeden Custom-Key `GameSetting.Vail.*` / `GameSetting.Survival.*`
  (Enemy-Spawn/-Gesundheit/-Schaden/-Aggression, Kreativmodus, Bäume mit einem Schlag,
  …): Sie werden bei der Erstellung in den Speicherstand kopiert.
- Zur Laufzeit kann ein Owner Cheats für die Sitzung mit
  `setgamesetupsetting GameSetting.Multiplayer.Cheats true` in der F1-Konsole
  umschalten; das überlebt keinen Neustart, außer der Speicherstand wurde damit
  erstellt.

## 10. Variablen-Referenz

| Variable | Standard | Bedeutung |
|---|---|---|
| `hostname` | Sons of the Forest | Name, der im Browser angezeigt wird. |
| `maxplayers` | 8 | Harte Obergrenze des Spiels ist 8. |
| `password` | *(leer)* | Beitritts-Passwort; leer = keins. |
| `gamemode` | normal | Gilt nur, wenn eine neue Welt erstellt wird. |
| `save_slot` | 1 | Slot-Nummer innerhalb von `config/Saves/`. |
| `save_mode` | continue | `continue` lädt/erstellt den Slot; `new` überschreibt ihn bei jedem Start. |
| `blobsync_port` | 5562 | Eigener UDP-Port für BlobSync (Spiel-Standard 9700). |
| `skip_net_test` | true | Überspringt den Public-Accessibility-Selbsttest (hinter NAT/VPN nötig). |
| `save_interval` | 120 | Sekunden zwischen Autosaves (Spiel-Standard 600). |
| `steam_app_id` | 1326470 | Env `SteamAppId`/`SteamGameId` der Binary (Spiel-App-ID, nicht das DS-Tool). |

## 11. Fallstricke (gemessen)

- **Heißer Neustart**, während die anonyme Steam-Sitzung noch belegt ist: endlose
  Schleife `Callback dispatcher is not initialized` — 1–2 Minuten warten und erneut
  starten. Ein gesunder Boot loggt `#DSL Steam server created.` und dann
  `Dedicated server loaded.`
- **Erster Boot** beendet sich mit „Please restart the server“ nach der
  Konfigurationsgenerierung — erwartet; erneut starten.
- **Prozessbaum**: Unter Wine ist es `xvfb-run` → `start.exe` →
  `SonsOfTheForestDS.exe`. Per PID killen; nur die exe zu killen lässt `wineserver`
  verwaist zurück.
- `Wine cannot find the FreeType font library` und Shader-Warnungen (llvmpipe) sind
  harmloses Rauschen.
- **`gamemode`/`CustomGameModeSettings` auf einem bestehenden Speicherstand tun
  nichts** — siehe §9.
- Das Verzeichnis `0084564602` ↔ `SaveSlot 84564602` (führende Nullen gehen im Argument
  verloren).
- Wenn das Web-Terminal des Panels nichts zeigt, ist das die `output.txt`-Sanitärlogik
  des Panels, nicht das Spiel: lies `/srv/gameap/.systemd-services/<uid>.log` und das
  eigene `config/logs/sotf_log_*.txt` des Spiels.
