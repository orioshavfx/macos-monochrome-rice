# monochrome-macos-rice

A monochrome macOS terminal setup: black, white and greys only.

## Screenshots

![btop, fastfetch and Claude Code in greys](docs/img/overview.png)

![Apple Music in the terminal, cmatrix, sysviz and tty-clock](docs/img/music-and-cmatrix.png)

![wallpicker: a carousel of wallpapers in greys, with the current one centred](docs/img/wallpicker.png)

- **kitty**: terminal, Hasklug Nerd Font, translucent background, grey theme
- **fish**: shell with fastfetch on start and short aliases (`ls` = lsd, `cat` = bat, `grep` = rg, ...)
- **cberry** ([cranberry](https://github.com/emreekici3/cranberry)): tiling window manager, with a small patch so binds work while a non-Latin layout (e.g. Russian) is selected
- **sysviz**: audio visualizer for the terminal
- **fastfetch**: grey system info
- **rice-settings**: a small native app to change all of the above (Opt+U or `setup`)
- **wallpicker**: a full-screen wallpaper carousel (Opt+W on the desktop), see [Wallpaper picker](#wallpaper-picker)
- **Neovim** with [LazyVim](https://www.lazyvim.org) and a grey colour scheme, see [Neovim](#neovim)
- **AppleMusicTUI** (`musicplayer`): Apple Music in the terminal, recoloured white, with a lyrics view (`l`); start it with `am`

macOS only. sysviz needs macOS 14.2 or newer.

## Shortcuts

| Keys | Action |
| --- | --- |
| Cmd + Enter | open a new kitty window |
| Opt + E | open Finder |
| Opt + U | open Rice Settings |
| Cmd + Opt + / | keybind cheatsheet (the Keybinds page of Rice Settings); on the desktop only |
| Opt + 1…6 | go to desktop 1…6 |
| Shift + Opt + 1…6 | send the focused window to desktop 1…6 |
| Ctrl + Opt + 1…6 | send the focused window there and go with it |
| Shift + drag a window by its title bar onto another | split that window in two, top and bottom (`mouse_insert_split`, changeable in Rice Settings > WM) |
| Opt + W | wallpaper picker: a full-screen carousel of `~/Pictures/Wallpapers/monochrome`. Left/Right to move, Return sets the picture on every display and Space, Escape closes. On the desktop only |

"On the desktop only": the bind works while the desktop has focus (click an empty part of it). Inside an app the key press goes to the app as usual. `~/bin/on-desktop` does the check; put it in front of any bind command to get the same behaviour.

All shortcuts are listed on the **Keybinds** page of Rice Settings, read from `cberryrc` each time it opens.

## Install

```sh
git clone https://github.com/orioshavfx/macos-monochrome-rice.git
cd macos-monochrome-rice && ./install.sh
```

The script is safe to run again. It may ask for your password (Homebrew installer, some casks).

## What gets installed

| What | Where |
| --- | --- |
| Xcode Command Line Tools (if missing; the script stops, run it again afterwards) | system |
| Homebrew (if missing, official installer from brew.sh) | `/opt/homebrew` |
| Brewfile: fish, fastfetch, cmatrix, bat, fd, lsd, btop, tty-clock, neovim, tree-sitter-cli, lazygit, fzf, ripgrep, zoxide, mole, go, rust; casks kitty, zotero, font-hasklug-nerd-font | Homebrew |
| fisher (fetched from GitHub) and the plugins in `configs/fish/fish_plugins` | `~/.config/fish` |
| `cberry`, built from cranberry `42b5ed9` + `patches/cranberry-latin-layout.patch` + `patches/cranberry-split-by-size.patch` + `patches/cranberry-insert-axis.patch` | `~/bin/cberry` |
| `musicplayer`, built from AppleMusicTUI `eb796cc` + `patches/applemusictui.patch` | `~/bin/musicplayer` |
| `sysviz`, built from sysviz `v0.2.0` | `~/bin/sysviz` |
| `configs/btop` (a grey btop theme, `themes/monochrome.theme`) and `configs/wallpicker` | `~/.config/btop`, `~/.config/wallpicker` |
| Rice Settings app (sources in `rice-settings/`) | `~/Applications/rice-settings.app`, sources in `~/bin/rice-settings` |
| `configs/kitty`, `fish`, `cranberry`, `fastfetch`, `sysviz`, `rice-settings`, `nvim` | `~/.config/<name>/` |
| `configs/bin/on-desktop` (runs a command only while the desktop has focus) | `~/bin/on-desktop` |
| LazyVim and its plugins (`nvim --headless "+Lazy! sync"`; skipped with a warning when offline, then nvim fetches them on first start) | `~/.local/share/nvim/lazy` |
| [wallpicker](https://github.com/orioshavfx/Wallpicker) (Swift app for opt+w, fetched at a pinned commit and built like cberry; skipped with a warning if it does not build) | `~/bin/wallpicker` |
| Sublime Text: `Theme - Gravity` (via Package Control), UI theme Gravity, colour scheme Monokai Gravity; VSCodium: `cweijan.onedark-modern`, theme One Dark Modern. Only the theme keys of their settings are changed, after a backup; skipped if the editor is not installed | the editors' settings |
| cberry login service (`cberry install`, `cberry start`) | `~/Library/LaunchAgents` |
| `eval "$(brew shellenv)"`, only if missing, so kitty finds fish | `~/.zprofile` |

Existing files that differ are saved first as `<file>.bak-<timestamp>`. Nothing is deleted.

## Manual steps

1. **Accessibility for cberry.** System Settings > Privacy & Security > Accessibility: add `~/bin/cberry`, then run `~/bin/cberry restart`. After each re-run of the installer the binary is rebuilt: remove it from the list, add it again, restart.
2. **Hide Others shortcut.** macOS uses Cmd+Opt+H for Hide Others, which clashes with the cberry `cmd + alt - h` resize bind. In System Settings > Keyboard > Keyboard Shortcuts > App Shortcuts, add for All Applications the menu title `Hide Others` with Ctrl+Shift+Cmd+H.
3. **Desktop shortcuts.** Create desktops 1–6 in Mission Control and turn on System Settings > Keyboard > Keyboard Shortcuts > Mission Control > Switch to Desktop 1…6; cberry falls back on them when it cannot switch at once.
4. **Font.** kitty uses Hasklug Nerd Font (installed by the Brewfile). To use another one, change `font_family` in `~/.config/kitty/kitty.conf` or pick it in Rice Settings.
5. Open kitty, then press Opt+U or type `setup`.

On first use macOS also asks to let your terminal capture system audio (sysviz) and control Music (musicplayer). The lyrics view sends the track title and artist to [lrclib.net](https://lrclib.net).

## Wallpaper picker

Opt+W opens **wallpicker**, a separate full-screen carousel. It starts on the wallpaper that is set now, shows the previous and next pictures on either side, and labels each one with its filename. The source lives in its own repository, [orioshavfx/Wallpicker](https://github.com/orioshavfx/Wallpicker), and can be built on its own too.

- Each theme has its own folder: this rice uses `~/Pictures/Wallpapers/monochrome` (the installer creates it and sets it in `~/.config/wallpicker/config.toml`). Pictures in the repo's `wallpapers/` folder are copied there on install; pictures already there are never overwritten. The folder and the carousel accent colour can be changed on the Wallpaper page of Rice Settings.
- Left and Right move through the carousel. Return sets the picture on every display and every Space. Escape closes without changing anything.
- Return writes the picture into macOS's wallpaper store (`~/Library/Application Support/com.apple.wallpaper/Store/Index.plist`) and restarts WallpaperAgent. Before each change the store is copied to `~/.local/state/monochrome-macos-rice/wallpaper-backup`, so the original can be copied back by hand.
- If macOS refuses the write, allow `wallpicker` under Privacy & Security > Full Disk Access.

## Neovim

`nvim` starts LazyVim with the config from `configs/nvim` (installed to `~/.config/nvim`):

- colour scheme [lackluster](https://github.com/slugbyte/lackluster.nvim): the interface in the greys of kitty's Monochrome theme, code in soft low-saturation syntax colours (strings sage, keywords lavender, types teal, functions steel blue). For greys only, set `vim.g.rice_color_syntax = false` in `lua/config/options.lua`;
- no background of its own (`lua/config/autocmds.lua` keeps it empty): nvim draws on kitty's translucent background edge to edge, so no frame of a different colour shows around it;
- `lua/config/options.lua`: relative line numbers, no wrap, 8 lines of scroll margin;
- `lua/config/keymaps.lua`: `jk` leaves insert mode, `Space w` saves. Every other key is LazyVim's (`Space` opens the menu of them);
- add plugins as files in `~/.config/nvim/lua/plugins/`, or LazyVim extras with `:LazyExtras`.

`EDITOR` is set to `nvim` in fish. The installer fetches the plugins; `:Lazy` updates them.

## Rice Settings

The app opens on Overview; the window is 60% of the screen wide and 70% high. Pages:

- **Overview**: the build (version, commit, build time, macOS), which parts are installed in `~/bin`, and **Updates**. When the app opens it checks GitHub for new commits of the checkout you installed from. If there are any, **Update** opens kitty running `./install.sh --update` there (pull, rebuild what changed, open the app again) and closes the app.
- **Keybinds**: a cheatsheet of every bind in `cberryrc` (windows, desktops, apps) and the mouse actions. Also opens with Cmd+Opt+/ on the desktop.
- **Terminal**: kitty font, opacity, background colour, cursor and colours (every change reloads the open kitty windows); fish aliases: rename, delete (Delete) and add.
- **WM (Cranberry)**: gaps, padding, split ratio, border, the mouse keys and the split-on-drop direction; on the **Keys** tab every bind: type or record a new combo, **Edit** its command, **Delete** it, or add a new bind (combo + any `cberry` or shell command). Keys: letters, digits, named keys (return, tab, space, arrows, f1-f20, ...) and any other key by its code, e.g. `0x2c` for `/`. Each change runs `cberry reload`.
- **Wallpaper**, **sysviz**, **fastfetch**, **App**.

`rice-settings --page NAME` (or `open -n ~/Applications/rice-settings.app --args --page NAME`) opens a page: `overview`, `keybinds`, `terminal`, `wm`, `wallpaper`, `sysviz`, `fastfetch`, `app`; a running app switches to it.

```sh
setup           # opens ~/Applications/rice-settings.app, builds it first if missing
setup --build   # rebuilds it from ~/bin/rice-settings and opens it
```

Or build it by hand: `sh ~/bin/rice-settings/build.sh`.

## Uninstall

```sh
~/bin/cberry stop; ~/bin/cberry uninstall
rm ~/bin/cberry ~/bin/musicplayer ~/bin/sysviz ~/bin/wallpicker ~/bin/on-desktop
rm -rf ~/Applications/rice-settings.app ~/bin/rice-settings ~/.local/state/monochrome-macos-rice
```

To restore a config, find its backups and copy one back:

```sh
ls ~/.config/*/*.bak-* ~/.config/fish/functions/*.bak-* ~/.zprofile.bak-* 2>/dev/null
cp ~/.config/kitty/kitty.conf.bak-20260101-120000 ~/.config/kitty/kitty.conf
```

Homebrew packages stay; remove them with `brew uninstall` if you like.

## Credits

- [cranberry](https://github.com/emreekici3/cranberry) by emreekici3, MIT
- [AppleMusicTUI](https://github.com/sebasreateguib/AppleMusicTUI) by Sebastian Reategui, MIT
- [sysviz](https://github.com/orioshavfx/sysviz) by orioshavfx, MIT
- [fisher](https://github.com/jorgebucaran/fisher) by Jorge Bucaran, MIT

This repo: MIT, see [LICENSE](LICENSE).
