# Documentación — Servidor dedicado de Sons of the Forest (GameAP)

> Notas operativas para la config publicada en
> [`neyzerth/gameap-sotf`](https://github.com/neyzerth/gameap-sotf). Medido en este
> host; donde un comportamiento no está probado, va marcado como tal.

## 1. Instalación y creación

1. **Admin → Games → Import** → subir `sons-of-the-forest.gameap.yaml`.
   Resultado: juego `sotf`, un mod `Default`, 10 variables.
2. **Admin → Game servers → Create**: juego *Sons of the Forest*, mod *Default*,
   **Install files: YES**. SteamCMD instala la app 2465200 (~3.3 GB) con el comando
   habitual del panel — sin forzar plataforma.
3. Puertos (todos **UDP**):

   | Campo del panel | Valor |
   |---|---|
   | Server port (puerto de juego) | el puerto de juego que elijas |
   | Query port | **27015** (o 27016) — imprescindible para verse en LAN (ver §4) |
   | var `blobsync_port` | `5562` (default del template; el del juego es 9700) |

4. Variables: `hostname`, `maxplayers` (1–8), `password`, `gamemode`, `save_slot`,
   `save_mode`, `skip_net_test` (dejar `true`), `save_interval` (default `120`),
   `steam_app_id` (dejar `1326470`).
5. **Start**. El primer arranque tarda 2–4 min (crea el prefijo de Wine y genera la
   config) y puede decir *Please restart the server*; el segundo ya levanta el mundo.

> Lanzador alternativo: el wrapper `start.sh` del repo — descargar: https://raw.githubusercontent.com/neyzerth/gameap-sotf/main/start.sh — (prepara Wine/Xvfb, prefijo
> dentro del server-dir, env `SteamAppId`/`SteamGameId`, `steam_appid.txt`). El comando
> Linux del YAML publicado es autocontenido y no lo necesita; el wrapper queda para
> quien lo prefiera. Si lo usas, súbelo a la raíz del server-dir y `chmod 755`.

## 2. Requisitos en el nodo

```bash
# Debian/Ubuntu
sudo apt install -y wine xvfb
```

- Wine 11.23 staging verificado. Wine 9.0 de Ubuntu **no** se probó.
- Alternativa portable (sin apt): los builds de Wine de Kron4ek
  (`wine-11.23-staging-amd64.tar.xz`); apunta `WINE_BIN` a su binario `wine` y asegúrate
  de que Xvfb/Xauth estén disponibles (`apt-get download … && dpkg -x` funciona sin root).
- Si el arranque se queja de `msvcp140`/`vcruntime140`:
  `WINEPREFIX=<server-dir>/.wine winetricks -q vcrun2022`.

## 3. Cómo se comporta el proceso

- El binario es `SonsOfTheForestDS.exe`; el player de Unity necesita un display X
  aunque sea headless, de ahí Xvfb. `-nographics` igual requiere X.
- **Env obligatorio**: `SteamAppId`/`SteamGameId` = **1326470** (el *juego*, no la
  herramienta DS 2465200) y un `steam_appid.txt` con ese número en el server-dir —
  exactamente lo que hace el `StartSOTFDedicated.bat` oficial. El template lo aporta
  vía la var `steam_app_id` (el daemon exporta cada var como variable de entorno).
- `-userdatapath ./config` concentra todo el estado en `config/`:
  `dedicatedserver.cfg`, `ownerswhitelist.txt`, `SonsGameSettings.cfg`, `Saves/`,
  `logs/`. Respaldar `config/` (server parado) es un backup completo del mundo.
- Los flags de la línea de comandos ganan sobre `dedicatedserver.cfg` — editar el
  archivo solo importa para claves que **no** son flags (`LanOnly`,
  `CustomGameModeSettings`, …), y esas persisten.
- El primer arranque crea la config con defaults y sale pidiendo un reinicio; el
  segundo levanta el mundo (~2 min hasta `Dedicated server loaded.`).
- Memoria: el proceso Unity usa ~4 GB RSS con llvmpipe (render por software); con GPU
  real sería menos.

## 4. Conexión y descubrimiento

- **La pestaña LAN solo escanea puertos fijos.** Medido con tcpdump en el cliente:
  abrir Multiplayer → Join → LAN manda un query de 25 bytes a `255.255.255.255` en
  **27015–27020, 26900–26905, 4242, 27215**. Si el QueryPort no está en esa lista, la
  pestaña LAN sale vacía aunque el server conteste A2S en su puerto. Fix: QueryPort
  **27015** (o 27016).
- **El server se registra con su IP pública.** Con
  `SkipNetworkAccessibilityTest=true` el server igual aparece en la lista de Steam y
  `ISteamApps::GetServersAtAddress` devuelve `IPpublica:queryport` + `gameport`. El
  diálogo Direct connect **no** manda paquetes a la dirección que escribiste: resuelve
  contra ese directorio, y el GamePort no contesta A2S (solo el QueryPort). De ahí el
  «Game server not found» con IP privada (ZeroTier/LAN) y el server sano, si el router
  no tiene NAT loopback/hairpin ni port-forwarding hacia la IP pública.
- **`LanOnly: true`** añade la etiqueta `LanOnly` al listado de Steam y rompe el
  Connect desde favoritos; déjalo en `false` salvo que quieras solo LAN.
- **Comprobar el query sin credenciales**:
  `curl 'https://api.steampowered.com/ISteamApps/GetServersAtAddress/v0001/?addr=<IPpublica>:<queryport>&format=json'`
  — lista el server con su `gamedata` (modo, `LanOnly`, …).
- **Firewall en el host**: abrir el router no basta — UFW (o tu firewall) también debe
  permitir los puertos UDP en el host. Con el forward hecho, los paquetes que llegan
  por la interfaz WAN si no se descartan localmente.
- Un broadcast LAN nunca cruza una VPN (ZeroTier): los amigos remotos necesitan
  forwarding (o una IP pública) — el juego no tiene NAT traversal propio.
- Cliente y server deben reportar la **misma build** (el listado muestra p. ej.
  `0.11.3.0.0`); `SkipNetworkAccessibilityTest` no arregla un mismatch de versión.
- Muchos adaptadores de red en el cliente (bridges de Docker, Tailscale, ZeroTier,
  varias NICs) pueden hacer que Steam elija la interfaz equivocada para el
  descubrimiento LAN; en ese caso, bajar temporalmente los demás adaptadores es el
  workaround documentado.

## 5. Guardar y apagar sin perder progreso

- El juego **no guarda al apagar** y no tiene comando stdin para forzarlo (`/save` y
  `/shutdown` son comandos de la consola in-game — `cheatstick` + F1, solo
  owner/admin — y este juego no tiene RCON). Verificado en vivo: las líneas escritas
  en el FIFO stdin del proceso se ignoran.
- Guarda automáticamente cada `SaveInterval` segundos (default 600; template: **120**)
  y loguea `Autosave complete. Time: …`. Al apagar, el server vuelve al **último**
  autosave; todo lo posterior se pierde. Regla práctica: **apaga justo después de una
  línea `Autosave complete`** — con 120 s la pérdida máxima es ~2 min.
- Fix durable (a nivel host, fuera de este template): un drop-in systemd `ExecStopPre`
  que espere un `Autosave complete` fresco en el log antes de dejar pasar el stop.
- `SaveMode: new` sobrescribe el slot en cada arranque — úsalo solo si quieres un mundo
  nuevo cada vez.

## 6. Un personaje por mundo (y los de los invitados)

- El `SaveData.zip` del mundo contiene **un solo** perfil de jugador
  (`PlayerInventorySaveData`, `PlayerStateSaveData`, `PlayerClothingSystemSaveData`,
  `PlayerArmourSystemSaveData`, `HotkeysSaveData`) y ningún dato de personaje por
  SteamID (los SteamID aparecen solo en `MultiplayerPlayerRolesSaveData.json`, la lista
  de roles).
- Ese perfil único —el personaje del host del co-op en un save migrado— lo hereda el
  **primer jugador que entra** al dedicado. Los demás entran con personaje nuevo.
- Los datos personales de los invitados (inventario, posición, notas) viven en la PC de
  **cada invitado** (`…\Saves\<SteamID64>\MultiplayerClient\` en Windows; bajo el
  prefijo de Proton en Linux) y nunca viajan con el save del mundo. No hay forma
  soportada de fusionar varios personajes en el mundo dedicado.
- Para jugar con *tu* personaje: para el server, respalda el mundo, reemplaza las
  cinco entradas `Player*.json` dentro del `SaveData.zip` del mundo por las tuyas (de
  tu SaveData de cliente), verifica el contenido y reinicia. Eso cambia el perfil único
  del mundo — no crea personajes por jugador.

## 7. Importar un mundo que ya existe

Un server es solo un directorio; lo único que vale la pena traer es `config/` (el
binario lo re-descarga el panel).

Rutas en Windows a buscar:

- Dedicado: `C:\Users\<usuario>\AppData\LocalLow\Endnight\SonsOfTheForestDS\`
  (o lo que apunte `-userdatapath`) → `Saves\DedicatedServer\Multiplayer\<slot>\`,
  `dedicatedserver.cfg`, `ownerswhitelist.txt`, `SonsGameSettings.cfg`.
- Co-op hospedado (no dedicado):
  `…\LocalLow\Endnight\SonsOfTheForest\Saves\<SteamID64>\Multiplayer\<slot>\` —
  copiado a `Saves/DedicatedServer/Multiplayer/<slot>` funciona igual.

El nombre de la carpeta del slot tiene 10 dígitos (`0084564602` = `SaveSlot 84564602`);
contiene `<Nombre>.name` (archivo vacío; el nombre del archivo es el nombre visible),
`SaveData.zip` y `SaveDataThumbnail.png`.

Antes del primer arranque: `save_mode: continue` (no `new`), `gamemode` acorde al modo
del `GameSetupSaveData.json` del save, query port ≠ game port, y
`ownerswhitelist.txt` con los SteamID64 de los admins (uno por línea; `#` para
comentarios).

## 8. Administración

- **Owners**: SteamID64, uno por línea, en `config/ownerswhitelist.txt`, leído al
  arrancar. Obtienen el panel de admin in-game (kick/ban/promover, menú de pausa). Sin
  owners el server se juega normal; solo pierdes el panel de admin (y los trucos por
  consola los gobierna el ajuste del mundo, §9).
- **Sin RCON** y el panel no lista jugadores de este juego (`query_port` solo se
  guarda). El QueryPort sí contesta A2S_INFO, así que herramientas/bots externos pueden
  consultarlo.
- Entradas/salidas de jugadores se ven en el log de stdout (`Steam auth successful …
  username`, `Unregistering client …`) — esa es la fuente que leería un watcher
  (bot/plugin).

## 9. Trucos y modo custom

- Los trucos se activan por mundo: `GameSetting.Multiplayer.Cheats: true`. **No** es un
  flag top-level del cfg y es **todo o nada** — todo jugador conectado puede abrir la
  consola F1 (antes `cheatstick`), no solo los owners.
- `CustomGameModeSettings` en `dedicatedserver.cfg` se lee **solo cuando `GameMode` es
  `custom` y se está creando un save nuevo**. En un save existente el bloque se ignora,
  sea cual sea el modo. Para usarlo: slot vacío (o `SaveMode: new`) + `gamemode: custom`.
- Lo mismo aplica a cada clave custom `GameSetting.Vail.*` / `GameSetting.Survival.*`
  (spawn/salud/daño/agresión de enemigos, modo creativo, árboles de un hit, …): se copian
  al save al crearlo.
- En runtime un owner puede activar los trucos para la sesión con
  `setgamesetupsetting GameSetting.Multiplayer.Cheats true` en la consola F1; eso no
  persiste tras un reinicio salvo que el save se haya creado con ellos.

## 10. Referencia de variables

| Variable | Default | Qué es |
|---|---|---|
| `hostname` | Sons of the Forest | Nombre visible en el navegador. |
| `maxplayers` | 8 | El tope del juego es 8. |
| `password` | *(vacío)* | Contraseña de entrada; vacío = sin contraseña. |
| `gamemode` | normal | Solo aplica al crear un mundo nuevo. |
| `save_slot` | 1 | Número de slot dentro de `config/Saves/`. |
| `save_mode` | continue | `continue` carga/crea el slot; `new` lo sobrescribe en cada arranque. |
| `blobsync_port` | 5562 | Puerto UDP dedicado del BlobSync (default del juego 9700). |
| `skip_net_test` | true | Salta el autotesteo de accesibilidad pública (necesario tras NAT/VPN). |
| `save_interval` | 120 | Segundos entre autoguardados (default del juego 600). |
| `steam_app_id` | 1326470 | Env `SteamAppId`/`SteamGameId` del binario (app del juego, no del DS). |

## 11. Pitfalls (medidos)

- **Reinicio en caliente** mientras la sesión anónima de Steam sigue ocupada: bucle
  infinito de `Callback dispatcher is not initialized` — espera 1–2 min y vuelve a
  arrancar. Un arranque sano loguea `#DSL Steam server created.` y luego
  `Dedicated server loaded.`
- **Primer arranque** sale con «Please restart the server» tras generar la config —
  esperado; vuelve a arrancar.
- **Árbol de procesos**: bajo Wine es `xvfb-run` → `start.exe` →
  `SonsOfTheForestDS.exe`. Mata por PID; matar solo el exe deja `wineserver` huérfano.
- `Wine cannot find the FreeType font library` y los warnings de shaders (llvmpipe) son
  ruido inofensivo.
- **`gamemode`/`CustomGameModeSettings` en un save existente no hacen nada** — ver §9.
- La carpeta `0084564602` ↔ `SaveSlot 84564602` (los ceros a la izquierda se pierden en
  el argumento).
- Si la terminal web del panel no muestra nada, es la fontanería `output.txt` del
  panel, no el juego: lee `/srv/gameap/.systemd-services/<uid>.log` y el propio
  `config/logs/sotf_log_*.txt` del juego.
