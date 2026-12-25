# Troubleshooting

[Back to the README](../README.md)

## macOS 27.3 limitations

macOS 27.3 no longer lets cberry move windows between desktops, and the rice depends on that in a few places. Until Apple changes this, these are known gaps:

- **Moving windows between desktops.** Shift+Opt+1…6, Ctrl+Opt+1…6 and Cmd+Shift+H/L switch desktops but do not move the focused window. To move a window, drag it onto another desktop in Mission Control.
- **Scratchpad.** Opt+T opens Finder as an ordinary window. It does not float or hide. To keep Finder on every desktop, right-click Finder in the Dock, then choose Options > Assign To > All Desktops.

Still working: tiling, focus, resize and swap binds, switching desktops with Opt+1…6 and with trackpad swipes, the wallpicker, sysviz, musicplayer and Rice Settings.

### paneru instead

[paneru](apps.md#paneru), the other window manager of the rice, hits the same limit with macOS desktops, but sending windows to its own virtual workspaces works on 27.3. Switch in Rice Settings > WM.

### The experimental patch

`patches/cranberry-carry.patch` tries to bring moving windows between desktops back: cberry drags the window for real and holds it longer while the desktops switch. It is not a confirmed fix. In testing on 27.3 it did not bring the binds back reliably, so it is off unless you choose it:

```sh
./install.sh --carry-patch      # build cberry with it
./install.sh --no-carry-patch   # build cberry without it (the default)
```

On macOS 27.3 and newer the installer asks once. The choice is kept for later runs and updates. Changing it rebuilds cberry, so its Accessibility permission has to be granted again.

### Accessibility

macOS 27.3 also split the Accessibility permission: add `~/bin/cberry` under Privacy & Security > **System & App Protection Override** as well as **Accessibility** (again after every rebuild). Everything works on macOS 27.2.x.

## kitty

- kitty uses `dark-theme.auto.conf` (or the light / no-preference one) instead of `current-theme.conf` while macOS is in that mode, when the file exists. The rice installs all three, each only `include current-theme.conf`; an older one of these files (e.g. from kitty's theme picker) otherwise keeps an old theme and hides colour changes.
- Check which font kitty really uses: `kitty --debug-font-fallback --hold -e true` (the "Normal face" line), and the installed names: `kitty +list-fonts --psnames | rg -i hasklug`.
- Icons (Nerd Font glyphs) come from Symbols Nerd Font Mono through `symbol_map`, so they show even where Hasklug lacks one (e.g. the newer Material Design icons LazyVim uses).
- nvim draws no background of its own; with one, kitty's padding around the text grid shows as a frame of another colour.

## Title bars

- kitty's title bar takes the terminal's background colour (`macos_titlebar_color background`); Rice Settings > Terminal sets it to the system bar, any colour, or hides it (a hidden or shown bar applies to windows kitty opens after the change, so quit kitty with Cmd+Q).
- macOS has no setting for the title bars of all apps: each app draws its own. Closest to the monochrome look: System Settings > Appearance > Dark, and Accent colour Graphite.

## Wallpapers

- Earlier versions used `~/Pictures/Wallpapers` itself. Pictures there are not moved; to see them in wallpicker again, move them into the theme's folder:
  ```sh
  cd ~/Pictures/Wallpapers && find . -maxdepth 1 -type f -exec mv {} monochrome/ \;
  ```
- To ship pictures with the rice, put them into `wallpapers/` in the repo.

## Shell

- In fish `grep` is `rg`; use `command grep` for grep's own options.
- fish stops a command when a wildcard matches nothing (unlike bash); quote it or copy whole folders.

## Steam

See [Steam](steam.md).
