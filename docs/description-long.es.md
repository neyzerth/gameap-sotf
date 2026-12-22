# Sons of the Forest — servidor dedicado para GameAP

> Servidor dedicado de **Sons of the Forest** (app de Steam **2465200**, herramienta
> «Sons Of The Forest Dedicated Server»). El build solo existe para Windows, así que en
> Linux corre bajo **Wine + Xvfb**; en Windows, de forma nativa. Importa el YAML en
> GameAP (*Admin → Games → Import*) y crea un servidor.

## Lo que trae esta plantilla

- **La instalación funciona nativa**: el panel instala la app 2465200 con su comando
  SteamCMD habitual también en Linux (Steam solo publica un depósito Windows para ella,
  pero SteamCMD lo baja en Linux sin forzar la plataforma — verificado: *«Success! App
  '2465200' fully installed»*, 3.3 GB).
- **Todos los puertos son configurables** desde el panel: `port` (juego), `query_port`
  y la variable del puerto BlobSync.
- **Variables**: nombre del servidor, máximos jugadores (1–8), contraseña, modo de
  juego, slot de partida, modo de guardado, puerto BlobSync, «saltar prueba de red»,
  **intervalo de autoguardado** y el app id de Steamworks que usa el binario.
- **Sin archivos extra**: el comando de arranque en Linux es autocontenido
  (`xvfb-run` + `wine`), así que la config funciona tal cual tras importarla. En el repo
  hay también la variante con script wrapper ([`start.sh`](https://raw.githubusercontent.com/neyzerth/gameap-sotf/main/start.sh)), documentada en el README.

## Requisitos

| Plataforma | Requisito |
|---|---|
| Nodo Linux | `wine` y `xvfb` instalados (`sudo apt install -y wine xvfb` en Debian/Ubuntu). La versión probada es Wine 11.23 staging; un build portable también sirve apuntando `WINE_BIN`. |
| Nodo Windows | Nada extra — el bundle ejecuta `SonsOfTheForestDS.exe` directo. |

## Puertos (todos UDP)

| Puerto | Uso | Notas |
|---|---|---|
| Puerto de juego (`port`) | Gameplay | El que usan los jugadores en *Direct connect* / favoritos de Steam. |
| Puerto de query (`query_port`) | Navegador de servidores de Steam y LAN | **Usa 27015** (o 27016): el navegador LAN del juego solo escanea puertos fijos (27015–27020, 26900–26905, 4242, 27215). Con cualquier otro puerto la pestaña LAN sale vacía. |
| Puerto BlobSync (`blobsync_port`, default **5562**) | Sincronización de blobs | El default del juego es 9700; 5562 cae en el rango que muchos firewalls ya abren (5500–5599). |

> El panel guarda `query_port` pero **no tiene servicio de query** para este juego
> (verificado en el código del panel): la columna de jugadores queda vacía aunque el
> QueryPort conteste A2S_INFO real. No lo leas como un fallo.

## Limitaciones conocidas (medidas, no supuestas)

- **Solo autoguardado**: el juego guarda cada `SaveInterval` segundos (default 600, esta
  plantilla: **120**) y **no guarda al apagar**. Apagar el servidor pierde todo lo que
  pasó desde la última línea `Autosave complete` de la consola. Apaga justo después de
  que aparezca. Los comandos escritos en la consola del proceso (`/save`, `/shutdown`)
  no hacen nada — son comandos de la consola in-game (`cheatstick` + F1 como
  owner/admin), y este juego no tiene RCON.
- **Un solo perfil de jugador en el mundo**: un mundo dedicado trae un único perfil de
  personaje (inventario/estado/ropa/armadura) — el del host del co-op. El primer jugador
  en entrar lo hereda; los demás entran con personaje nuevo. Los personajes de los
  invitados **no** viajan con el save del mundo; los datos de cada invitado viven en su
  propia PC.
- **Modo de juego y ajustes custom solo al crear el mundo**: cambiar `gamemode` (o
  `CustomGameModeSettings` como `GameSetting.Multiplayer.Cheats`) en un save existente
  no hace nada. Crea un slot nuevo para aplicarlos.
- **Prueba de red**: deja `SkipNetworkAccessibilityTest` activo (`skip_net_test=true`)
  detrás de NAT/Zerotier — si no, el autotesteo se niega a arrancar aunque los jugadores
  puedan entrar.
- **«Game server not found»** en Direct connect suele ser resolución de nombres, no el
  servidor: con `SkipNetworkAccessibilityTest` el server se registra con su **IP pública**
  y el diálogo Direct no manda paquetes a la dirección que escribiste. Usa el navegador
  de servidores / favoritos, o entra por ZeroTier/LAN con el puerto visible en LAN (27015).
- **Carrera en reinicios en caliente**: reiniciar mientras la sesión anónima de Steam
  sigue ocupada entra en bucle con `Callback dispatcher is not initialized` — espera
  1–2 minutos y vuelve a arrancar.
- **Sin RCON ni lista de jugadores en el panel** — la administración va por
  `ownerswhitelist.txt` (un SteamID64 por línea, leído al arrancar) y el menú de pausa
  in-game.

## Repo

[`neyzerth/gameap-sotf`](https://github.com/neyzerth/gameap-sotf) — YAML, script wrapper
y esta documentación. El YAML es el artefacto importable; el script es un lanzador
alternativo para quien prefiera wrapper.
