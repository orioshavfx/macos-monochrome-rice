#!/usr/bin/env bash
# Copies the Steam theme and its ProtonDB plugin to where Millennium looks for them and turns them on.
# Usage: steam/install.sh [--select]
#   --select  make this the active theme again even if it was installed before
# ../install.sh runs this too, and installs Millennium itself.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STEAM_DIR="$HOME/Library/Application Support/Steam/Steam.AppBundle/Steam/Contents/MacOS"
MILLENNIUM_DIR="$HOME/Library/Application Support/Millennium"
CONFIG="$MILLENNIUM_DIR/config.json"
MARK="$HOME/.local/state/monochrome-macos-rice/steam-theme.activated"
THEME="monochrome-rice"
PLUGIN="rice-protondb"

[ -d "$STEAM_DIR" ] || { echo "Steam not found: install it, sign in once and quit it." >&2; exit 1; }
if pgrep -xq steam_osx; then
    # Millennium writes its settings when Steam quits, over anything changed meanwhile.
    echo "Steam is running: quit it (Cmd+Q) and run this again." >&2
    exit 1
fi

mkdir -p "$STEAM_DIR/millennium/themes" "$MILLENNIUM_DIR/plugins/$PLUGIN" "$(dirname "$MARK")"
rm -rf "$STEAM_DIR/millennium/themes/$THEME"
cp -R "$HERE/theme" "$STEAM_DIR/millennium/themes/$THEME"
cp -R "$HERE/plugin/$PLUGIN/." "$MILLENNIUM_DIR/plugins/$PLUGIN/"
echo "installed  $STEAM_DIR/millennium/themes/$THEME ($(sed -n 's/.*"version": "\(.*\)".*/\1/p' "$HERE/theme/skin.json"))"
echo "installed  $MILLENNIUM_DIR/plugins/$PLUGIN"

# Turned on once, on the first install: a theme or plugin choice made in Steam later stays.
if [ "${1:-}" = "--select" ] || [ ! -e "$MARK" ]; then
    if [ -e "$CONFIG" ]; then
        cp -p "$CONFIG" "$CONFIG.bak-$(date +%Y%m%d-%H%M%S)"
    fi
    python3 "$HERE/../scripts/steam-config.py" "$CONFIG" theme "$THEME"
    python3 "$HERE/../scripts/steam-config.py" "$CONFIG" plugin "$PLUGIN"
    touch "$MARK"
    echo "selected   the theme and the ProtonDB plugin"
fi
