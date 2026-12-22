#!/usr/bin/env bash
# Sons of the Forest dedicated server (Windows build) on Linux.
# GameAP runs this with the arguments of the game mod's start_cmd_linux, e.g.
#   ./start.sh -userdatapath ./config -dedicatedserver.GamePort 5560 ...
# It only sets up Wine/Xvfb and hands every argument through untouched.

set -uo pipefail

cd "$(dirname "$(readlink -f "$0")")" || exit 1

EXE="SonsOfTheForestDS.exe"

# Steamworks id of the GAME (1326470), not of the dedicated-server tool (2465200).
# StartSOTFDedicated.bat sets the same values; without them the BlobSync/Steam side
# of the server does not come up.
export SteamAppId="${SteamAppId:-1326470}"
export SteamGameId="${SteamGameId:-1326470}"
printf '%s\n' "$SteamAppId" > steam_appid.txt

# Prefix inside the server directory: the gameap user's $HOME stays clean and a
# broken prefix is thrown away with the server, not repaired in place.
export WINEPREFIX="${WINEPREFIX:-$PWD/.wine}"
export WINEDEBUG="${WINEDEBUG:--all}"
export WINEDLLOVERRIDES="${WINEDLLOVERRIDES:-mscoree,mshtml=}"

WINE="${WINE_BIN:-$(command -v wine 2>/dev/null || echo /usr/bin/wine)}"
XVFB="${XVFB_RUN:-$(command -v xvfb-run 2>/dev/null || echo /usr/bin/xvfb-run)}"

if [ ! -x "$WINE" ]; then
  echo "[sotf] FATAL: wine not found at '$WINE'. Install it: sudo apt install wine winetricks" >&2
  exit 127
fi

if [ ! -f "$EXE" ]; then
  echo "[sotf] FATAL: $EXE not found in $PWD - the server files are not installed" >&2
  exit 127
fi

# Wine needs an X display even for a headless Unity player; Xvfb provides one.
if [ ! -x "$XVFB" ]; then
  echo "[sotf] FATAL: xvfb-run not found at '$XVFB'. Install it: sudo apt install xvfb" >&2
  exit 127
fi

mkdir -p config

if [ ! -d "$WINEPREFIX" ]; then
  echo "[sotf] first start: creating the wine prefix at $WINEPREFIX (this takes a minute)"
  "$XVFB" -a --server-args="-screen 0 1280x720x24" "$WINE" wineboot -u >/dev/null 2>&1 || true
fi

echo "[sotf] wine: $("$WINE" --version 2>/dev/null) | prefix: $WINEPREFIX"
echo "[sotf] args: $*"

# -a : pick a free display number, so nothing collides with another server
exec "$XVFB" -a --server-args="-screen 0 1280x720x24" \
  "$WINE" "./$EXE" "$@"
