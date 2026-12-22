# Sons of the Forest — template para GameAP (Linux + Wine)

Servidor dedicado de **Sons of the Forest** (The Forest 2) para el panel de este host.
El build de Endnight es **solo Windows** (PE32+, `SonsOfTheForestDS.exe`); en Linux corre
bajo **Wine** con un display virtual (**Xvfb**).

Archivos:

| Archivo | Qué es |
|---|---|
| `sons-of-the-forest.gameap.yaml` | Juego + mod `Default` para **Admin → Games → Import** (formato GameAP YAML) |
| `start.sh` | Wrapper que va **dentro del server-dir**: prepara Wine/Xvfb y pasa los argumentos del panel |

## Verificado el 2026-12-13 (medido, no supuesto)

| Cosa | Resultado |
|---|---|
| Descarga SteamCMD `+login anonymous +app_update 2465200 validate` | **Funciona en Linux sin `+@sSteamCmdForcePlatformType windows`** — `Success! App '2465200' fully installed`, **3.3 GB** |
| Arranque con Wine 11.23 (staging) + Xvfb | **Sí**: `[Self-Tests] Self tests passed`, la config se genera y los 3 puertos UDP quedan escuchando |
| Servidor realmente sirviendo | **Sí**: `A2S_INFO` por UDP/query contesta `Test GameAP` / `Normal` / `sotf` / `Sons Of the Forest` con `maxplayers 4` (los valores de nuestros argumentos) y el mundo se creó en `config/Saves/DedicatedServer/Multiplayer/0000000001` + `Autosave complete` |
| Consumo medido | **~4 GB RSS** del proceso Unity (render por software llvmpipe; con GPU real sería menos), 6 núcleos, y **~5 min** del arranque al primer autosave |
| Argumentos `-dedicatedserver.*` | Aplicados: el log ecoa `"BlobSyncPort": 5592` y `ss -uln` muestra los 3 puertos elegidos |
| `SkipNetworkAccessibilityTest true` | `[Networking] Public accessibility procedure skipped...` (sin esto el server no arranca detrás de NAT/ZeroTier) |
| Sin GPU real (llvmpipe) | Solo *warnings* de shaders (`Crest`, `Standard`) y `Wine cannot find the FreeType font library`: **no impiden arrancar** |

El daemon de GameAP **no** sabe forzar la plataforma de SteamCMD (su comando es
`steamcmd.sh +force_install_dir … +login anonymous +app_update <id> validate +quit`), pero no hace
falta: el app 2465200 solo tiene depósito Windows y SteamCMD lo baja igual en Linux. Por eso el
juego lleva `steam_app_id_linux: 2465200` y el botón **Install/Update del panel funciona nativo**.

## Requisitos en el nodo (una vez, con sudo)

```bash
sudo apt install -y wine xvfb
# solo si el arranque se queja de msvcp140/vcruntime140:
# sudo apt install -y winetricks && WINEPREFIX=<server-dir>/.wine winetricks -q vcrun2022
```

Wine de Ubuntu (9.0) **no se probó**; lo verificado es **Wine 11.23 staging**. Si el 9.0 falla, la
alternativa sin apt es el build portable de Kron4ek (probado aquí):

```bash
cd ~/ && curl -sLO https://github.com/Kron4ek/Wine-Builds/releases/download/11.23/wine-11.23-staging-amd64.tar.xz
tar xf wine-11.23-staging-amd64.tar.xz    # binario en wine-11.23-staging-amd64/bin/wine
```
…y en `start.sh` apuntar `WINE_BIN=/ruta/wine-11.23-staging-amd64/bin/wine`.

## Instalación en el panel

1. **Admin → Games → Import (GameAP)** → subir `sons-of-the-forest.gameap.yaml`.
   Queda el juego `sotf` con un mod `Default` y 8 variables.
2. **Admin → Game servers → Create**: juego *Sons of the Forest*, mod *Default*,
   **Install files: YES**, `Install command` por defecto (SteamCMD, ~3.3 GB en disco, ~3-4 min).
3. Puertos (todos **UDP**). El `Query port` **tiene que ser 27015** (o 27016): la pestaña LAN del
   juego escanea solo puertos fijos — medido con tcpdump en el cliente: broadcast a
   27015–27020, 26900–26905, 4242 y 27215. Con el QueryPort en 5561 la lista LAN sale vacía
   aunque el server conteste.

   | Campo del panel | Valor |
   |---|---|
   | `Server port` (GamePort) | `5560` (rango 5500-5599 abierto a ZeroTier) |
   | `Query port` | **`27015`** (imprescindible para LAN/servidor fijo; abrir 27015/udp a ZeroTier si van a entrar amigos por ahí) |
   | var `blobsync_port` | `5562` (default del template; el del juego es 9700) |

4. **Files → raíz del server-dir → Upload** `start.sh` y darle permiso `755`
   (`chmod` desde el propio file manager). Sin ese archivo el arranque falla con
   `failed to resolve executable`.
5. Variables del servidor (tab **Settings/Vars**): `hostname`, `maxplayers` (1-8),
   `password`, `gamemode`, `save_slot`, `save_mode`, `skip_net_test` (dejar `true`).
6. **Start** desde el panel. El primer arranque tarda **2-4 min** (crea el prefijo de Wine, genera
   `config/`, y avisa `Please restart the server.`); el segundo ya levanta el mundo.

## Qué esperar y qué no

- **Sin RCON**: no existe en este juego. El panel muestra el proceso arriba y la consola (stdout), pero
  **no** la lista de jugadores: el panel v4.5.11 no tiene servicio de query (verificado en el código:
  `query_port` solo se guarda y se usa como `{query_port}`), así que la columna de jugadores queda vacía.
  El `QueryPort` **sí** responde `A2S_INFO` real (comprobado con un socket UDP: nombre, mapa y
  `maxplayers`), o sea que un bot o script puede leer estado/jugadores por ahí — el panel no lo hace.
- El server **no** se puede administrar por consola más allá del log; los admins se definen por
  SteamID en `config/ownerswhitelist.txt` (una línea por SteamID64, `#` para comentarios) y se
  aplican al reiniciar.
- **Máximo 8 jugadores**, no hay setting por encima.
- Los jugadores entran por **IP:GamePort** (ZeroTier `172.24.0.10:5560`). El navegador de servidores
  de Steam depende del test de accesibilidad pública, que aquí se salta: reparte la IP directa.
- `dedicatedserver.cfg` **se regenera con valores por defecto** y los argumentos de la línea de
  comandos los sobrescriben; para cambiar algo que no esté en las variables del template, edita ese
  archivo con el server parado (los flags del panel ganan).

## Pitfalls medidos

- **Reinicio en caliente → `Callback dispatcher is not initialized` en bucle y el server no levanta.**
  Es la sesión anónima de Steam todavía ocupada (rate limit): esperar 1-2 min y volver a arrancar.
  El arranque bueno se reconoce por `#DSL Steam server created.` en el log.
- El proceso bajo Wine son **3** (`xvfb-run`, `start.exe`, `SonsOfTheForestDS.exe`): al matar, matar
  los tres (`pkill -f SonsOfTheForestDS.exe` deja huérfano `wineserver`).
- `Wine cannot find the FreeType font library` → instalar `libfreetype6` (en Ubuntu ya viene).
- El log del juego va a `config/logs/sotf_log_<fecha>.txt` además del stdout del panel.

## Respaldar

Todo el estado de la partida vive en **`config/`**: `dedicatedserver.cfg`, `ownerswhitelist.txt`,
`SonsGameSettings.cfg`, `Saves/` y `logs/`. Copiar `config/` (con el server parado) es un backup
completo; el resto (3.3 GB) se re-descarga con el botón Update del panel.

## Alternativa: ¿Proton?

Proton es un fork de Wine pensado para que el **cliente** de Steam renderice juegos con DXVK/vkd3d
dentro del Steam Linux Runtime (pressure-vessel). Para un servidor dedicado anónimo no aporta nada:
no hay render, hay que falsear `STEAM_COMPAT_CLIENT_INSTALL_PATH`/`STEAM_COMPAT_DATA_PATH` y arrastrar
el runtime completo. **Wine** es lo que usan los eggs de Pterodactyl/Pelican y los hostings para este
juego, y es lo probado aquí.
