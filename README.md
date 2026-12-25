# monochrome-macos-rice

A monochrome macOS setup: black, white and greys only. Two tiling window managers to choose from (one like bspwm, one like niri), a terminal with everything in it, and matching themes for the editors and Steam, installed by one script.

![btop, fastfetch and Claude Code in greys](docs/img/overview.png)

![Apple Music in the terminal, cmatrix, sysviz and tty-clock](docs/img/music-and-cmatrix.png)

![wallpicker: a carousel of wallpapers in greys, with the current one centred](docs/img/wallpicker.png)

![Steam's library in the theme of the rice, split diagonally: the black background on the left, the grey one on the right](docs/img/steam.png)

## Install

```sh
git clone https://github.com/orioshavfx/macos-monochrome-rice.git
cd macos-monochrome-rice && ./install.sh
```

The script is safe to run again. It may ask for your password (Homebrew installer, some casks). Existing configs that differ are saved next to the new ones as `<file>.bak-<timestamp>`; nothing is deleted.

Then:

1. Add `~/bin/cberry` under System Settings > Privacy & Security > **Accessibility** and run `~/bin/cberry restart`. On macOS 27.3 add it under **System & App Protection Override** too.
2. Create desktops 1–6 in Mission Control and turn on their shortcuts (Keyboard > Keyboard Shortcuts > Mission Control).
3. Open kitty and press Opt+U for Rice Settings.

[Installing](docs/install.md) has the remaining steps, the full list of what goes where, and how to uninstall.

> **macOS 27.3 breaks parts of cberry.** Binds that move a window to another desktop only switch desktops, and the scratchpad opens as a normal window. Tiling, focus and switching desktops still work. Details: [macOS 27.3 limitations](docs/troubleshooting.md#macos-273-limitations).

### On macOS 27.3: with or without the patch

There is an optional cberry patch that tries to bring moving windows between desktops back. It is **experimental**: a confirmed fix does not exist yet, so cberry is built without it unless you choose it. The installer asks once on macOS 27.3 and newer, or choose yourself:

```sh
./install.sh --carry-patch      # cberry with the patch
./install.sh --no-carry-patch   # cberry without it (the default)
```

The choice is kept for later runs and updates. Changing it rebuilds cberry, so give it the Accessibility permission again afterwards. [More about the patch](docs/troubleshooting.md#the-experimental-patch).

### cberry or paneru

The rice has two window managers. If you know the Linux ones:

| | Like | How windows are laid out |
| --- | --- | --- |
| **[cberry](https://github.com/emreekici3/cranberry)** (default) | [bspwm](https://github.com/baskerville/bspwm) | they share the screen: a new window splits an existing one |
| **[paneru](https://github.com/karinushka/paneru)** | [niri](https://github.com/YaLTeR/niri) | they stand side by side on a strip you scroll through: a new window never shrinks the others |

With paneru the strip follows a **three-finger swipe** on the trackpad, with acceleration; it is built with a small [patch](docs/apps.md#three-finger-swipe) for that.

One runs at a time. Switch in Rice Settings > **WM**, or in a terminal:

```sh
~/bin/rice-wm paneru
~/bin/rice-wm cberry
```

On macOS 27.3 paneru cannot move windows between desktops either, but it has virtual workspaces of its own, and sending a window to one of them works there. What differs: [paneru](docs/apps.md#paneru).

## What's in it

| | |
| --- | --- |
| **[cberry](https://github.com/emreekici3/cranberry)** | tiling window manager in the manner of bspwm, patched so binds also work in a non-Latin layout (e.g. Russian) |
| **[paneru](https://github.com/karinushka/paneru)** | scrolling window manager in the manner of niri, patched for three-finger swipes, off until you [switch to it](#cberry-or-paneru) |
| **kitty** + **fish** | translucent grey terminal in Hasklug Nerd Font; fastfetch on start, short aliases (`ls` = lsd, `cat` = bat, `grep` = rg, `o` = open this folder in Finder) |
| **Rice Settings** | a small native app to change all of this: Opt+U or `setup` ([more](docs/apps.md#rice-settings)) |
| **wallpicker** | full-screen wallpaper carousel: Opt+W on the desktop ([more](docs/apps.md#wallpaper-picker)) |
| **Neovim** | [LazyVim](https://www.lazyvim.org) with a grey colour scheme ([more](docs/apps.md#neovim)) |
| **musicplayer** | Apple Music in the terminal, with lyrics (`l`): start it with `am` |
| **sysviz**, **btop**, **fastfetch**, **cmatrix**, **tty-clock** | visualizer, system monitor and the rest, in greys |
| **Steam** | its own theme, ProtonDB ratings and Steam Play for Mac ([more](docs/steam.md)) |
| **Sublime Text**, **VSCodium** | matching themes, if the editors are installed |

macOS only. sysviz needs macOS 14.2 or newer.

## Steam

A theme made for this rice: framed blocks, monospace labels, covers in full colour. It covers the library, store and community, and switches between a black and a grey background with `bg:` in the bottom right corner. A game's library page shows its [ProtonDB](https://www.protondb.com) rating.

The installer sets it up when Steam is installed and closed: [Millennium](https://steambrew.app) loads the theme, [NotProton](https://github.com/NotProtonNot/NotProton) runs Windows games (it needs CrossOver, which is paid). To leave Steam alone, run `./install.sh --no-steam`. Neither tool is made by Valve. Setup, limits and removal: [Steam](docs/steam.md).

## Shortcuts

| Keys | Action |
| --- | --- |
| Cmd + Enter | open a new kitty window |
| Opt + E | open Finder |
| Opt + U | open Rice Settings |
| Cmd + Opt + / | keybind cheatsheet (the Keybinds page of Rice Settings); on the desktop only |
| Opt + 1…6 | go to desktop 1…6 |
| Shift + Opt + 1…6 | send the focused window to desktop 1…6 (broken on macOS 27.3, see [the optional patch](#on-macos-273-with-or-without-the-patch)) |
| Ctrl + Opt + 1…6 | send the focused window there and go with it (broken on macOS 27.3) |
| Cmd + Shift + L / H | send the focused window to the next / previous desktop (broken on macOS 27.3) |
| Shift + drag a window by its title bar onto another | split that window in two, top and bottom (`mouse_insert_split`, changeable in Rice Settings > WM) |
| Opt + W | wallpaper picker: a full-screen carousel of `~/Pictures/Wallpapers/monochrome`. Left/Right to move, Return sets the picture on every display and Space, Escape closes. On the desktop only |

"On the desktop only": the bind works while the desktop has focus (click an empty part of it). Inside an app the key press goes to the app as usual. `~/bin/on-desktop` does the check; put it in front of any bind command to get the same behaviour.

These are the binds with cberry. Most are the same with paneru; the differences are [here](docs/apps.md#paneru). All shortcuts are listed on the **Keybinds** page of Rice Settings, read from the config of the window manager in use each time it opens.

## Terminal commands

Small fish functions for video work, in `configs/fish/functions`:

| Command | What it does |
| --- | --- |
| `chk FILE...` | show the codec, profile and size of each video |
| `fit FILE [MB]` | compress a video to fit a size (20 MB if not given): H.264, two passes, saved next to it as `FILE_20mb.mp4` and copied to the clipboard, ready to paste into a chat |
| `copyf FILE` | copy a file to the clipboard, like Cmd + C in Finder |
| `toprores FILE\|FOLDER...` | convert videos to ProRes 422 HQ with all readable audio tracks, saved as `FILE_prores.mov`. A folder converts every video in it (`toprores .` for this one); finished ones are skipped, and a notification comes at the end |
| `newproj ae\|td "NAME"` | make a project folder for After Effects or TouchDesigner in `~/Documents/Projects`, with `footage` inside, and open it |

`setup` opens Rice Settings.

## More

- [Installing](docs/install.md): what gets installed, manual steps, switching rices, uninstall
- [Rice Settings, wallpicker and Neovim](docs/apps.md)
- [Steam](docs/steam.md)
- [Troubleshooting](docs/troubleshooting.md): macOS 27.3, kitty, title bars, wallpapers, shell

To update, run `./install.sh --update`, or use Rice Settings > Overview > Updates.

## Credits

- [cranberry](https://github.com/emreekici3/cranberry) by emreekici3, MIT
- [AppleMusicTUI](https://github.com/sebasreateguib/AppleMusicTUI) by Sebastian Reategui, MIT
- [sysviz](https://github.com/orioshavfx/sysviz) by orioshavfx, MIT
- [Millennium](https://github.com/SteamClientHomebrew/Millennium) by Project Millennium; [NotProton](https://github.com/NotProtonNot/NotProton) by NotProtonNot; [protondb-millennium](https://github.com/unicxrn/protondb-millennium) by unicxrn, the idea for the ratings; [Graphite](https://github.com/sluhtie/graphite-steam) by sluhtie, whose source shows how a theme reaches Steam's own data
- [fisher](https://github.com/jorgebucaran/fisher) by Jorge Bucaran, MIT

This repo: MIT, see [LICENSE](LICENSE).
