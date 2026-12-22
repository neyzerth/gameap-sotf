# Sons of the Forest — dedicated server for GameAP

> **Sons of the Forest** dedicated server (Steam app **2465200**, "Sons Of The Forest
> Dedicated Server" tool). The build only exists for Windows, so on Linux it runs under
> **Wine + Xvfb**; on Windows it runs natively. Import the YAML into GameAP
> (*Admin → Games → Import*) and create a server.

## What this template gives you

- **Install works natively**: the panel installs app 2465200 with its regular SteamCMD
  command on Linux too (Steam only ships a Windows depot for it, but SteamCMD fetches it
  on Linux without forcing the platform — verified: *"Success! App '2465200' fully
  installed"*, 3.3 GB).
- **All ports are configurable** from the panel: `port` (game), `query_port` and the
  BlobSync port variable.
- **Variables**: server name, max players (1–8), password, game mode, save slot, save
  mode, BlobSync port, "skip network test", **autosave interval** and the Steamworks app
  id used by the binary.
- **No extra files needed**: the Linux start command is self-contained
  (`xvfb-run` + `wine`), so the config works as-is after import. A wrapper-script variant
  ([`start.sh`](https://raw.githubusercontent.com/neyzerth/gameap-sotf/main/start.sh) in the repo) is also documented in the README.

## Requirements

| Platform | Requirement |
|---|---|
| Linux node | `wine` and `xvfb` installed (`sudo apt install -y wine xvfb` on Debian/Ubuntu). Wine 11.23 staging was the tested version; a portable build also works by pointing `WINE_BIN`. |
| Windows node | Nothing extra — the bundle runs `SonsOfTheForestDS.exe` directly. |

## Ports (all UDP)

| Port | Purpose | Notes |
|---|---|---|
| Game port (`port`) | Gameplay | The one players use in *Direct connect* / Steam favorites. |
| Query port (`query_port`) | Steam server browser & LAN | **Use 27015** (or 27016): the in-game LAN browser only scans fixed ports (27015–27020, 26900–26905, 4242, 27215). With any other port the LAN tab stays empty. |
| BlobSync port (`blobsync_port`, default **5562**) | Blob sync | The game's default is 9700; 5562 sits in the range many firewall setups already open (5500–5599). |

> The panel stores `query_port` but has **no query service** for this game (verified in
> the panel source): the player-count column stays empty even though the QueryPort
> answers real A2S_INFO. Don't read that as a failure.

## Known limitations (measured, not guessed)

- **Autosave only**: the game saves every `SaveInterval` seconds (default 600, this
  template: **120**) and does **not** save on shutdown. Stopping the server loses
  everything since the last `Autosave complete` line in the console. Stop right after
  that line appears. Commands typed in the process console (`/save`, `/shutdown`) do
  nothing — they are in-game console commands (`cheatstick` + F1 as owner/admin), and
  this game has no RCON.
- **One player profile in the world save**: a dedicated world carries a single character
  profile (inventory/state/clothing/armour) — the co-op host's. The first player to join
  inherits it; everyone else starts fresh. Guests' characters do **not** travel with the
  world save; each guest's data lives on their own PC.
- **Game mode & custom settings apply at world creation only**: changing `gamemode`
  (or `CustomGameModeSettings` such as `GameSetting.Multiplayer.Cheats`) on an existing
  save does nothing. Start a new slot to apply them.
- **Network test**: leave `SkipNetworkAccessibilityTest` on (`skip_net_test=true`)
  behind NAT/Zerotier — the self-test otherwise refuses to start even though players can
  connect.
- **"Game server not found"** in Direct connect is usually name resolution, not the
  server: with `SkipNetworkAccessibilityTest` the server registers with its **public IP**,
  and the Direct dialog doesn't send packets to the address you typed. Use the server
  browser / favorites, or reach it over ZeroTier/LAN with the LAN-visible port (27015).
- **Hot restart race**: restarting while the anonymous Steam session is still busy loops
  on `Callback dispatcher is not initialized` — wait 1–2 minutes and start again.
- **No RCON, no player list in the panel** — administration is via `ownerswhitelist.txt`
  (one SteamID64 per line, read at start) and the in-game pause menu.

## Repo

[`neyzerth/gameap-sotf`](https://github.com/neyzerth/gameap-sotf) — YAML, wrapper script
and this documentation. The YAML is the importable artifact; the script is an
alternative launcher for setups that prefer a wrapper.
