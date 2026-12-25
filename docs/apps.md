# Rice Settings, paneru, wallpicker and Neovim

[Back to the README](../README.md)

## Rice Settings

The app opens on Overview; the window is 60% of the screen wide and 70% high. Pages:

- **Overview**: the build (version, commit, build time, macOS), which parts are installed in `~/bin`, and **Updates**. When the app opens it checks GitHub for new commits of the checkout you installed from. If there are any, **Update** opens kitty running `./install.sh --update` there (pull, rebuild what changed, open the app again) and closes the app.
- **Keybinds**: a cheatsheet of every bind of the window manager in use (`cberryrc` or paneru's `init.lua`) and the mouse actions. Also opens with Cmd+Opt+/ on the desktop.
- **Terminal**: kitty font, opacity, background colour, title bar (system, background, any colour, or hidden), cursor and colours (every change reloads the open kitty windows); fish aliases: rename, delete (Delete) and add.
- **WM**: the switch between cberry and [paneru](#paneru). With cberry: gaps, padding, split ratio, border, the mouse keys and the split-on-drop direction; on the **Keys** tab every bind: type or record a new combo, **Edit** its command, **Delete** it, or add a new bind (combo + any `cberry` or shell command). Keys: letters, digits, named keys (return, tab, space, arrows, f1-f20, ...) and any other key by its code, e.g. `0x2c` for `/`. Each change runs `cberry reload`. With paneru: its binds and a button that opens its config.
- **Wallpaper**, **sysviz**, **fastfetch**, **App**.

`rice-settings --page NAME` (or `open -n ~/Applications/rice-settings.app --args --page NAME`) opens a page: `overview`, `keybinds`, `terminal`, `wm`, `wallpaper`, `sysviz`, `fastfetch`, `app`; a running app switches to it.

```sh
setup           # opens ~/Applications/rice-settings.app, builds it first if missing
setup --build   # rebuilds it from ~/bin/rice-settings and opens it
```

Or build it by hand: `sh ~/bin/rice-settings/build.sh`.

## paneru

[paneru](https://github.com/karinushka/paneru) is the second window manager of the rice, a scrolling one like [niri](https://github.com/YaLTeR/niri) (cberry is closer to bspwm). Only one runs at a time: switch on the **WM** page of Rice Settings or with `rice-wm cberry` / `rice-wm paneru`. The choice holds after a restart and for later runs of the installer. The other one is only switched off; its program, config and permissions stay. If the new one does not start, the old one comes back.

On its first start paneru asks for permission (Privacy & Security > Device Control and Data Access, Accessibility before macOS 27). After the installer rebuilt paneru, remove it from that list and allow it again.

The config is `~/.config/paneru/init.lua`. What differs from cberry:

- **Layout.** Windows stand on a strip that scrolls: [swipe with three fingers](#three-finger-swipe). A new window never makes the others smaller.
- **Opt+, / Opt+.** jump to the first / last window of the strip, **Shift+Opt+[ / ]** move the active window there.
- **Opt+1…6** go to paneru's own virtual workspaces inside the current macOS desktop, not to macOS desktops. Shift+Opt+1…6 sends a window there and stays, Ctrl+Opt+1…6 goes with it. Swipes with four fingers change macOS desktops. Shift+Opt + scroll up or down goes to the workspace above or below.
- **Cmd+Opt+H / L** make the active window narrower / wider; its neighbours keep their width and slide along. **Opt+R** switches between half and full width.
- **Opt+T** shows or hides Finder; its windows float on every virtual workspace.
- **Opt+W** and **Cmd+Opt+/** work on an empty virtual workspace or while the desktop has focus.
- **Opt+O** is an overview of all workspaces, **Opt+Return** restarts paneru, **Ctrl+Opt+Q** quits it (`rice-wm paneru` starts it again).
- Moving and resizing with fn + drag is a cberry feature.
- **Steam**, **Premiere** and **After Effects** join the strip through rules in `init.lua`. paneru applies them only when it starts, so press Opt+Return after opening Steam or an Adobe project.

A thin sliver of the windows on hidden workspaces stays visible in the bottom right corner: macOS does not let a window leave the screen completely.

### Three-finger swipe

Three fingers slide the strip, no key needed. Give them up in macOS first: System Settings > Trackpad > More Gestures, set **Swipe between full-screen applications** and **Mission Control** to four fingers. Otherwise macOS switches desktops at the same time.

The installer builds paneru 0.6.1 with `patches/paneru-three-fingers.patch` into `~/bin/paneru`, and `rice-wm` takes it before Homebrew's. The patch adds:

- acceleration: a slow swipe places the strip exactly, a quick one goes further and glides on;
- a stop at the first and last window (`continuous = false`);
- a tidy end: the window nearest the middle slides into the middle and gets the focus, instead of the strip stopping between two windows. The first and last window stop at the edge of the screen. Off with `center = false` in `gesture`;
- `scroll = { horizontal = false }`: Opt + scroll no longer slides the strip. Set it to `true` in `init.lua` to have that back, e.g. for a mouse.

To tune the acceleration, put three numbers into `~/.config/paneru/swipe-curve.txt`: the factor for a slow swipe, for a fast one, and the finger speed in cm/s halfway between. It is read at every touch; without the file it is `0.45 3.2 16`. How far a flick glides is `deceleration` in `init.lua`.

If the patched build fails, Homebrew's paneru is used: three fingers work there too, without the acceleration.

## Wallpaper picker

![wallpicker: a carousel of wallpapers in greys, with the current one centred](img/wallpicker.png)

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
