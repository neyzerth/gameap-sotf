# Documentation — Sons of the Forest dedicated server (GameAP)

> Operational notes for the config published at
> [`neyzerth/gameap-sotf`](https://github.com/neyzerth/gameap-sotf). Measured on this
> host; where a behaviour is not proven, it is marked as such.

## 1. Install & create

1. **Admin → Games → Import** → upload `sons-of-the-forest.gameap.yaml`.
   Result: game `sotf`, one mod `Default`, 10 variables.
2. **Admin → Game servers → Create**: game *Sons of the Forest*, mod *Default*,
   **Install files: YES**. SteamCMD installs app 2465200 (~3.3 GB) with the panel's
   regular command — no platform forcing needed.
3. Ports (all **UDP**):

   | Panel field | Value |
   |---|---|
   | Server port (game port) | game port of your choice |
   | Query port | **27015** (or 27016) — mandatory for LAN visibility (see §4) |
   | var `blobsync_port` | `5562` (template default; game default is 9700) |

4. Variables: `hostname`, `maxplayers` (1–8), `password`, `gamemode`, `save_slot`,
   `save_mode`, `skip_net_test` (leave `true`), `save_interval` (default `120`),
   `steam_app_id` (leave `1326470`).
5. **Start**. First start takes 2–4 min (Wine prefix creation + config generation) and
   may print *Please restart the server*; the second start loads the world.

> Alternative launcher: the `start.sh` wrapper in the repo — download: https://raw.githubusercontent.com/neyzerth/gameap-sotf/main/start.sh — (sets up Wine/Xvfb, prefix
> inside the server dir, `SteamAppId`/`SteamGameId` env, `steam_appid.txt`). The
> published YAML's Linux command is self-contained and does not need it; the wrapper is
> for anyone who prefers it. If you use the wrapper, upload it to the server-dir root
> and `chmod 755`.

## 2. Requirements on the node

```bash
# Debian/Ubuntu
sudo apt install -y wine xvfb
```

- Wine 11.23 staging was verified. Ubuntu's Wine 9.0 was **not** tested.
- Portable alternative (no apt): the Kron4ek Wine builds
  (`wine-11.23-staging-amd64.tar.xz`); point `WINE_BIN` at its `wine` binary and make
  sure Xvfb/Xauth are available (`apt-get download … && dpkg -x` works without root).
- If the boot complains about `msvcp140`/`vcruntime140`:
  `WINEPREFIX=<server-dir>/.wine winetricks -q vcrun2022`.

## 3. How the process behaves

- The binary is `SonsOfTheForestDS.exe`; the Unity player needs an X display even
  headless, hence Xvfb. `-nographics` still requires X.
- **Required env**: `SteamAppId`/`SteamGameId` = **1326470** (the *game*, not the DS
  tool 2465200) and a `steam_appid.txt` with that number in the server dir — exactly
  what the official `StartSOTFDedicated.bat` does. The template provides this through
  the `steam_app_id` variable (the daemon exports every variable as an environment
  variable).
- `-userdatapath ./config` concentrates the state in `config/`:
  `dedicatedserver.cfg`, `ownerswhitelist.txt`, `SonsGameSettings.cfg`, `Saves/`,
  `logs/`. Backing up `config/` (server stopped) is a complete world backup.
- The command-line flags win over `dedicatedserver.cfg` — editing the file only
  matters for keys that are **not** flags (`LanOnly`, `CustomGameModeSettings`, …),
  and those persist.
- First boot creates the config with defaults and exits asking for a restart; the
  second boot loads the world (~2 min to `Dedicated server loaded.`).
- Memory: the Unity process uses ~4 GB RSS on llvmpipe (software rendering); with a real
  GPU it would be less.

## 4. Joining & discovery

- **LAN tab only scans fixed ports.** Measured with tcpdump on the client: opening
  Multiplayer → Join → LAN sends a 25-byte query to `255.255.255.255` on
  **27015–27020, 26900–26905, 4242, 27215**. If the QueryPort is outside that list,
  the LAN tab is empty even though the server answers A2S on its port. Fix: QueryPort
  **27015** (or 27016).
- **The server registers with its public IP.** With
  `SkipNetworkAccessibilityTest=true` the server still appears in Steam's list, and
  `ISteamApps::GetServersAtAddress` returns `publicIP:queryPort` + `gameport`. The
  Direct-connect dialog does not send packets to the address you type — it resolves
  against that directory, and the GamePort does not answer A2S (only the QueryPort
  does). Hence "Game server not found" for a private IP (ZeroTier/LAN) with a healthy
  server unless the router has NAT loopback/hairpin or port forwarding to the public IP.
- **`LanOnly: true`** adds a `LanOnly` tag to the Steam listing and breaks Connect from
  favorites; keep it `false` unless you really only want LAN.
- **Query check without credentials**:
  `curl 'https://api.steampowered.com/ISteamApps/GetServersAtAddress/v0001/?addr=<publicIP>:<queryport>&format=json'`
  lists the server with its `gamedata` (game mode, `LanOnly`, …).
- **Firewall on the host**: opening the router is not enough — UFW (or your firewall)
  must also allow the UDP ports on the host. With a forward in place, packets arriving
  on the WAN interface are otherwise dropped locally.
- A broadcast LAN query never crosses a VPN (ZeroTier): remote friends need forwarding
  (or a public IP) — there is no NAT traversal in the game itself.
- Client and server must report the **same build** (the listing shows e.g.
  `0.11.3.0.0`); `SkipNetworkAccessibilityTest` does not fix a version mismatch.
- Many network adapters on the client (Docker bridges, Tailscale, ZeroTier, several
  NICs) can make Steam pick the wrong interface for LAN discovery; in that case,
  temporarily disabling the other adapters is the documented workaround.

## 5. Saving & stopping without losing progress

- The game **does not save on shutdown** and has no stdin command to force one
  (`/save` and `/shutdown` are in-game console commands — `cheatstick` + F1, owner/admin
  only — and this game has no RCON). Verified live: lines written to the process stdin
  FIFO are ignored.
- It autosaves every `SaveInterval` seconds (default 600; template: **120**) and logs
  `Autosave complete. Time: …`. Stopping the server returns to the **last** autosave;
  everything after it is lost. Practical rule: **stop right after an
  `Autosave complete` line** — with 120 s the worst-case loss is ~2 minutes.
- Durable fix (host-level, not in this template): a systemd drop-in `ExecStopPre` that
  waits for a fresh `Autosave complete` in the log before letting the stop proceed.
- `SaveMode: new` overwrites the slot on every start — only use it if you really want a
  fresh world each time.

## 6. One character per world (and the guests')

- The world `SaveData.zip` contains a **single** player profile
  (`PlayerInventorySaveData`, `PlayerStateSaveData`, `PlayerClothingSystemSaveData`,
  `PlayerArmourSystemSaveData`, `HotkeysSaveData`) and no per-SteamID character data
  (SteamIDs appear only in `MultiplayerPlayerRolesSaveData.json`, the roles list).
- That single profile — the co-op host's character in a migrated save — is inherited by
  the **first player who joins** the dedicated server. Everyone else starts with a new
  character.
- Guests' personal data (inventory, position, notes) lives on **each guest's own PC**
  (`…\Saves\<SteamID64>\MultiplayerClient\` on Windows; under the Proton prefix on
  Linux) and never travels with the world save. There is no supported way to merge
  several characters into the dedicated world.
- To play with *your* character instead: stop the server, back up the world, replace
  the five `Player*.json` entries inside the world's `SaveData.zip` with yours (from
  your client SaveData), verify contents, restart. That swaps the world's single
  profile — it does not create per-player characters.

## 7. Importing an existing world

A server is just a directory; only `config/` is worth bringing over (the binary is
re-downloaded by the panel).

Windows locations to look:

- Dedicated: `C:\Users\<user>\AppData\LocalLow\Endnight\SonsOfTheForestDS\`
  (or whatever `-userdatapath` points to) → `Saves\DedicatedServer\Multiplayer\<slot>\`,
  `dedicatedserver.cfg`, `ownerswhitelist.txt`, `SonsGameSettings.cfg`.
- Co-op hosted (not dedicated): `…\LocalLow\Endnight\SonsOfTheForest\Saves\<SteamID64>\Multiplayer\<slot>\`
  — copied to `Saves/DedicatedServer/Multiplayer/<slot>` it works the same.

Slot folder name is 10 digits (`0084564602` = `SaveSlot 84564602`); it contains
`<Name>.name` (empty file; the filename is the visible name), `SaveData.zip` and
`SaveDataThumbnail.png`.

Before first start: `save_mode: continue` (not `new`), `gamemode` matching the save's
`GameSetupSaveData.json` mode, query port ≠ game port, and `ownerswhitelist.txt` with
the admins' SteamID64 (one per line; `#` comments).

## 8. Administration

- **Owners**: SteamID64 one per line in `config/ownerswhitelist.txt`, read at start.
  They get the in-game admin panel (kick/ban/promote, pause menu). Without owners the
  server plays normally; you only lose the admin panel (and cheats via console are
  gated by the world setting, §9).
- **No RCON** and the panel has no player list for this game (`query_port` is only
  stored). The QueryPort does answer A2S_INFO, so external tools/bots can poll it.
- Player joins/leaves are visible in the stdout log (`Steam auth successful … username`,
  `Unregistering client …`) — that's the source a watcher (bot/plugin) would read.

## 9. Cheats & custom game mode

- Cheats are enabled per world: `GameSetting.Multiplayer.Cheats: true`. It is **not** a
  top-level cfg flag and it is **all-or-nothing** — every connected player can open the
  F1 console (`cheatstick` first), not only owners.
- `CustomGameModeSettings` in `dedicatedserver.cfg` is read **only when `GameMode` is
  `custom` and a new save is being created**. On an existing save the block is ignored,
  whatever the mode. To use it: empty slot (or `SaveMode: new`) + `gamemode: custom`.
- The same applies to every `GameSetting.Vail.*` / `GameSetting.Survival.*` custom key
  (enemy spawn/health/damage/aggression, creative mode, one-hit trees, …): they are
  copied into the save at creation.
- At runtime an owner can toggle cheats for the session with
  `setgamesetupsetting GameSetting.Multiplayer.Cheats true` in the F1 console; that does
  not persist across restarts unless the save was created with it.

## 10. Variable reference

| Variable | Default | Meaning |
|---|---|---|
| `hostname` | Sons of the Forest | Server name shown in the browser. |
| `maxplayers` | 8 | Hard cap of the game is 8. |
| `password` | *(empty)* | Join password; empty = none. |
| `gamemode` | normal | Applied only when a new world is created. |
| `save_slot` | 1 | Slot number inside `config/Saves/`. |
| `save_mode` | continue | `continue` loads/creates the slot; `new` overwrites it every start. |
| `blobsync_port` | 5562 | Dedicated UDP port for BlobSync (game default 9700). |
| `skip_net_test` | true | Skips the public-accessibility self-test (needed behind NAT/VPN). |
| `save_interval` | 120 | Seconds between autosaves (game default 600). |
| `steam_app_id` | 1326470 | `SteamAppId`/`SteamGameId` env for the binary (game app id, not the DS tool). |

## 11. Pitfalls (measured)

- **Hot restart** while the anonymous Steam session is busy: infinite
  `Callback dispatcher is not initialized` — wait 1–2 min, then start. A healthy boot
  logs `#DSL Steam server created.` then `Dedicated server loaded.`
- **First boot** exits with "Please restart the server" after generating the config —
  expected; start again.
- **Process tree**: under Wine it's `xvfb-run` → `start.exe` → `SonsOfTheForestDS.exe`.
  Kill by PID; killing only the exe leaves `wineserver` orphaned.
- `Wine cannot find the FreeType font library` and shader warnings (llvmpipe) are
  harmless noise.
- **`gamemode`/`CustomGameModeSettings` on an existing save do nothing** — see §9.
- The directory slot `0084564602` ↔ `SaveSlot 84564602` (leading zeros are dropped by
  the arg).
- If the panel's web terminal shows nothing, that's the panel's `output.txt` plumbing,
  not the game: read `/srv/gameap/.systemd-services/<uid>.log` and the game's own
  `config/logs/sotf_log_*.txt`.
