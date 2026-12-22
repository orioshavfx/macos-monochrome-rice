# Steam

[Back to the README](../README.md)

![Steam's library in the theme of the rice, split diagonally: the black background on the left, the grey one on the right](img/steam.png)

The installer sets this up when Steam is installed, has been opened once and is not running. Without Steam it does nothing. To leave Steam alone, run `./install.sh --no-steam`; later runs and updates keep that choice, and `--steam` undoes it.

- **Millennium** loads themes into Steam. It does not change Steam's own files: a login item waits for Steam to start and loads into it. macOS asks for your password the first time. Its macOS version is new (3.8.0, December 2026).
- **Theme.** Monochrome Rice, in `steam/`: blocks framed like btop, `library / store / community` as one line of tabs, a status line with the download and friends. Covers stay in colour.
  - Two backgrounds, `black` (kitty's) and `gray`: switch with `bg:` at the right end of the status line.
  - Store, community and help pages take the colours too. Millennium 3.8.0 does not style web pages on macOS ([#1049](https://github.com/SteamClientHomebrew/Millennium/issues/1049)), so the theme sends its styles there itself, through Millennium's interface for plugins. In a wide window the community page puts your games, hubs and search in a column beside the feed, framed as in the library. Sign-in and checkout pages are left as they are. If that fails, the status line says why. The details are in `~/.local/state/monochrome-macos-rice/logs/steam-theme.log`: which pages were found and whether they took the styles (site and section only, no full addresses).
  - Its game list groups by installed and not installed. Tools and dedicated servers are left out. For Steam's own list with collections, set Game list to Steam in the theme's options in Millennium.
  - Steam's pages keep their layout and turn grey: `recolor.js` rewrites the blues of Steam's stylesheets while they load, so new pages are covered without listing them.
  - The installer selects the theme once; if you pick another one, it stays. `steam/install.sh --select` installs and selects only the theme and the plugin. After editing `steam/src`, run `python3 steam/build.py <Millennium checkout>`.
- **ProtonDB.** A game's library page shows its [ProtonDB](https://www.protondb.com) rating in the frame's top line; click it for the reports. The ratings are for Proton on Linux: a hint for NotProton, not a promise. The plugin asks protondb.com for the game you open, once a day per game.
- **NotProton** adds Steam Play to Steam for Mac, so Windows games install and start from the library. It runs them with [CrossOver](https://www.codeweavers.com/crossover), a paid app that is not installed here. Open NotProton once and follow it.
  - It is not signed with an Apple Developer ID, so macOS blocks it at first. Allow it under Privacy & Security > Open Anyway, or run the command its authors give: `xattr -dr com.apple.quarantine /Applications/NotProton.app`.
  - Valve's own VAC games start in insecure mode, without matchmaking.
  - On macOS 27.3, controllers need Steam added under Privacy & Security > System & App Protection Override.

Both tools load code into the Steam client and are not made by Valve. If Steam misbehaves after one of its updates, run `~/bin/millennium uninstall` first and check NotProton's releases. If the theme does not appear, open Steam and run `~/bin/millennium load`.
