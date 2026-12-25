# Installing

[Back to the README](../README.md)

## What gets installed

| What | Where |
| --- | --- |
| Xcode Command Line Tools (if missing; the script stops, run it again afterwards) | system |
| Homebrew (if missing, official installer from brew.sh) | `/opt/homebrew` |
| Brewfile: fish, fastfetch, cmatrix, bat, fd, lsd, btop, tty-clock, neovim, tree-sitter-cli, lazygit, fzf, ripgrep, zoxide, ffmpeg, paneru, mole, go, rust; casks kitty, zotero, font-hasklug-nerd-font | Homebrew |
| fisher (fetched from GitHub) and the plugins in `configs/fish/fish_plugins` | `~/.config/fish` |
| `cberry`, built from cranberry `42b5ed9` + `patches/cranberry-latin-layout.patch` + `patches/cranberry-split-by-size.patch` + `patches/cranberry-insert-axis.patch`; with `--carry-patch` also the experimental `patches/cranberry-carry.patch`, see [macOS 27.3](troubleshooting.md#the-experimental-patch) | `~/bin/cberry` |
| `paneru`, built from paneru `v0.6.1` + `patches/paneru-three-fingers.patch`, see [three-finger swipe](apps.md#three-finger-swipe); if it does not build, Homebrew's paneru is used | `~/bin/paneru` |
| `musicplayer`, built from AppleMusicTUI `eb796cc` + `patches/applemusictui.patch` | `~/bin/musicplayer` |
| `sysviz`, built from sysviz `v0.2.0` | `~/bin/sysviz` |
| `configs/btop` (a grey btop theme, `themes/monochrome.theme`) and `configs/wallpicker` | `~/.config/btop`, `~/.config/wallpicker` |
| Rice Settings app (sources in `rice-settings/`) | `~/Applications/rice-settings.app`, sources in `~/bin/rice-settings` |
| `configs/kitty`, `fish`, `cranberry`, `paneru`, `fastfetch`, `sysviz`, `rice-settings`, `nvim` | `~/.config/<name>/` |
| `configs/bin/on-desktop` (runs a command only while the desktop has focus) | `~/bin/on-desktop` |
| `configs/bin/rice-wm` (switches between cberry and paneru) | `~/bin/rice-wm` |
| LazyVim and its plugins (`nvim --headless "+Lazy! sync"`; skipped with a warning when offline, then nvim fetches them on first start) | `~/.local/share/nvim/lazy` |
| [wallpicker](https://github.com/orioshavfx/Wallpicker) (Swift app for opt+w, fetched at a pinned commit and built like cberry; skipped with a warning if it does not build) | `~/bin/wallpicker` |
| Sublime Text: `Theme - Gravity` (via Package Control), UI theme Gravity, colour scheme Monokai Gravity; VSCodium: theme Dark Modern (built in, no extension). Only the theme keys of their settings are changed, after a backup; skipped if the editor is not installed | the editors' settings |
| Only if Steam is installed: Millennium `3.8.0` (checksum checked), the theme `steam/theme`, the plugin `steam/plugin/rice-protondb`, NotProton (cask, Apple silicon only). `--no-steam` skips all of it | `~/Library/Application Support/Millennium`, `~/bin/millennium`, `~/Library/LaunchAgents`; `millennium/themes/monochrome-rice` in Steam's folder; `/Applications/NotProton.app` |
| Login service of the window manager in use: cberry, or paneru if you [switched to it](apps.md#paneru) | `~/Library/LaunchAgents` |
| `eval "$(brew shellenv)"`, only if missing, so kitty finds fish | `~/.zprofile` |

Existing files that differ are saved first as `<file>.bak-<timestamp>`. Nothing is deleted.

## Manual steps

1. **Accessibility for cberry.** System Settings > Privacy & Security > Accessibility: add `~/bin/cberry`, then run `~/bin/cberry restart`. After each re-run of the installer the binary is rebuilt: remove it from the list, add it again, restart.
2. **Hide Others shortcut.** macOS uses Cmd+Opt+H for Hide Others, which clashes with the cberry `cmd + alt - h` resize bind. In System Settings > Keyboard > Keyboard Shortcuts > App Shortcuts, add for All Applications the menu title `Hide Others` with Ctrl+Shift+Cmd+H.
3. **Desktop shortcuts.** Create desktops 1–6 in Mission Control and turn on System Settings > Keyboard > Keyboard Shortcuts > Mission Control > Switch to Desktop 1…6; cberry falls back on them when it cannot switch at once.
4. **Font.** kitty uses Hasklug Nerd Font (installed by the Brewfile). To use another one, change `font_family` in `~/.config/kitty/kitty.conf` or pick it in Rice Settings.
5. Open kitty, then press Opt+U or type `setup`.

On first use macOS also asks to let your terminal capture system audio (sysviz) and control Music (musicplayer). The lyrics view sends the track title and artist to [lrclib.net](https://lrclib.net).

## After installing

- Quit kitty completely (Cmd+Q) and open it again: kitty reads fonts and `symbol_map` only when it starts. Open a new fish window for new aliases.
- When the installer rebuilt cberry (new cranberry revision or patch), macOS keeps the Accessibility grant for the old binary: remove cberry from Privacy & Security > Accessibility, add `~/bin/cberry` again, run `~/bin/cberry restart`. If binds type text instead of acting, or the scratchpad (Opt+T) misbehaves, check `~/bin/cberry doctor` and restart cberry.
- Restart Sublime Text once: Package Control installs the theme package on its next start.
- `./install.sh --update` runs `git pull --ff-only`; it stops when the checkout has local changes that clash. Commit or stash them first (Rice Settings > Overview > Updates says when there are local changes).

## Files the installer replaces

Every config it installs is copied over the old one, which is kept next to it as `<file>.bak-<timestamp>`. Nothing is deleted. In practice:

- `~/.config/fish/config.fish` is replaced, so aliases added with Rice Settings go too. Copy them back from the backup, or add them to `configs/fish/config.fish` in your checkout.
- `~/.config/cranberry/cberryrc` is replaced the same way, binds you added or changed included; your previous file is the newest `cberryrc.bak-*`.
- `~/.config/paneru/init.lua` too.
- `~/.config/nvim`: only files with the same names are replaced. An old `init.vim` stays and clashes with `init.lua` (nvim warns about two configs); remove or rename it.

## Switching between rices

The rices of this family (this one and its Catppuccin twin) install the same tools to the same places, so one is installed at a time: run `./install.sh` in the other checkout to switch. Each brings its own kitty, nvim, btop, fastfetch, sysviz, wallpicker and editor themes, and its own wallpaper folder.

## Uninstall

```sh
~/bin/millennium uninstall; rm ~/bin/millennium
rm -rf ~/Library/Application\ Support/Steam/Steam.AppBundle/Steam/Contents/MacOS/millennium/themes/monochrome-rice
rm -rf ~/Library/Application\ Support/Millennium/plugins/rice-protondb
~/bin/rice-wm cberry   # only if paneru is in use: stops it and removes its login item
~/bin/cberry stop; ~/bin/cberry uninstall
rm ~/bin/rice-wm ~/bin/cberry ~/bin/paneru ~/bin/musicplayer ~/bin/sysviz ~/bin/wallpicker ~/bin/on-desktop
rm -rf ~/Applications/rice-settings.app ~/bin/rice-settings ~/.local/state/monochrome-macos-rice
```

To restore a config, find its backups and copy one back:

```sh
ls ~/.config/*/*.bak-* ~/.config/fish/functions/*.bak-* ~/.zprofile.bak-* 2>/dev/null
cp ~/.config/kitty/kitty.conf.bak-20260101-120000 ~/.config/kitty/kitty.conf
```

NotProton: remove it from Steam inside the app first, then `brew uninstall --cask notproton`.

Homebrew packages stay; remove them with `brew uninstall` if you like.
