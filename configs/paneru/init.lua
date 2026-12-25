-- paneru config of the rice: the binds of cberryrc, as far as paneru can do them.
-- Installed to ~/.config/paneru/init.lua. paneru reads it again on every save.
-- Switch between cberry and paneru in Rice Settings > WM, or with `rice-wm paneru`.
--
-- Rice Settings lists the lines of the form   bind("KEYS", ACTION)  -- DESCRIPTION

local HOME = os.getenv("HOME")
local ROWS = 6 -- virtual workspaces; add bind lines below when you raise it

paneru.setup {
  default_workspaces = ROWS,

  options = {
    focus_follows_mouse = true,
    mouse_follows_focus = true,
    animation_speed = 14.0,
    window_resize_step = 0.05,
    -- Pixels of off-screen windows that stay visible at the edges and in the corner.
    sliver_width = 1,
    -- Hold fn and move the mouse to change a window's width: remove the two dashes.
    -- mouse_resize_modifier = "fn",
    -- The widths Opt+R switches between, as shares of the screen.
    preset_column_widths = { 0.5, 1.0 },
  },

  -- Every window adds 7 px of its own (rule `all`): 14 px between windows, 10 px at the edges.
  padding = { top = 3, bottom = 3, left = 3, right = 3 },

  -- Slide the strip with three fingers. macOS wants three fingers for its own desktops too:
  -- give it four in System Settings > Trackpad > More Gestures.
  -- horizontal = false: Opt + scroll belongs to the app. true: it slides the strip too (for a mouse).
  -- Shift + Opt + scroll goes to the virtual workspace above or below.
  swipe = {
    continuous = false,
    deceleration = 2.0, -- how soon a flick with three fingers comes to rest: 1 glides far, 10 stops at once
    -- vertical = true: three fingers up or down switch paneru's virtual workspaces.
    -- center = true: after a swipe the nearest window slides into the middle and gets the focus.
    gesture = { fingers_count = 3, vertical = false, center = true },
    scroll = { horizontal = false, modifier = "alt", vertical_modifier = "shift" },
  },

  decorations = {
    active = { border = { enabled = true, color = "#FFFFFF", width = 2.0 } },
  },

  -- 0: the overview shows snapshots of the windows instead of live video.
  overview = { live_previews = 0 },

  windows = {
    all = { title = ".*", horizontal_padding = 7, vertical_padding = 7 },
    rice_settings = {
      title = ".*",
      bundle_id = "com.oriosha.rice-settings",
      floating = true,
      grid = "20:20:4:3:12:14",
    },
    -- Finder floats in the middle and is on every virtual workspace (Opt+T).
    finder = {
      title = ".*",
      bundle_id = "com.apple.finder",
      floating = true,
      grid = "6:6:1:1:4:4",
    },
    -- Steam draws its own window, so paneru leaves it out unless told to take it. Only the main
    -- window: Steam's menus and notifications are windows too and must stay out.
    steam = {
      title = "^Steam$",
      bundle_id = "com.valvesoftware.steam.helper",
      manage = true,
      floating = false,
    },
    -- Premiere and After Effects do not list their windows, paneru only finds them while it starts:
    -- press Opt+Return once the project is open. Dialogs opened later stay out by themselves.
    -- Premiere: only the project window, which has the project file in its title.
    premiere = { title = "\\.prproj", role = "AXLayoutArea", manage = true, floating = false },
    after_effects = {
      title = ".*",
      bundle_id = "com.adobe.AfterEffects.application",
      role = "AXLayoutArea",
      manage = true,
      floating = false,
    },
    -- Windows of plugins, such as the search bar of Command Frame: ordinary macOS windows, they float.
    after_effects_plugins = {
      title = ".*",
      bundle_id = "com.adobe.AfterEffects.application",
      role = "AXWindow",
      floating = true,
    },
  },
}

local bind = paneru.bind
local SETTINGS = HOME .. "/Applications/rice-settings.app"

-- Starts a shell command and does not wait for it.
local function start(command)
  os.execute(command .. " >/dev/null 2>&1 &")
end

local function run(command)
  return function() start(command) end
end

-- Shows an app, or hides it when it is in front.
local function toggle_app(bundle_id)
  return run("'" .. SETTINGS .. "/Contents/MacOS/rice-settings' --toggle-app " .. bundle_id)
end

-- Runs a command only on the desktop: on an empty virtual workspace, or when the desktop has
-- focus (~/bin/on-desktop checks that).
local function on_desktop(command)
  return function(ws)
    for _, window in ipairs(ws:workspace_windows(ws:current() or 1)) do
      if window.visible then
        start("'" .. HOME .. "/bin/on-desktop' " .. command)
        return
      end
    end
    start(command)
  end
end

-- Sends the window to the next or previous virtual workspace, round and round; you stay.
local function send_step(step)
  return function(ws)
    local target = ((ws:current() or 1) - 1 + step) % ROWS + 1
    paneru.run("window virtualsendnum " .. target)
  end
end

-- Focus
bind("alt - h", "window focus west")  -- Focus window left
bind("alt - j", "window focus south")  -- Focus window down
bind("alt - k", "window focus north")  -- Focus window up
bind("alt - l", "window focus east")  -- Focus window right
bind("alt - comma", "window focus first")  -- First window of the strip
bind("alt - period", "window focus last")  -- Last window of the strip

-- Swap
bind("shift + alt - h", "window swap west")  -- Swap window left
bind("shift + alt - j", "window swap south")  -- Swap window down
bind("shift + alt - k", "window swap north")  -- Swap window up
bind("shift + alt - l", "window swap east")  -- Swap window right
bind("shift + alt - leftbracket", "window swap first")  -- Move window to the start of the strip
bind("shift + alt - rightbracket", "window swap last")  -- Move window to the end of the strip

-- Columns
bind("ctrl + alt + shift - h", "window stack")  -- Put window into the column on the left
bind("ctrl + alt + shift - l", "window unstack")  -- Take window out of its column
bind("alt - s", "window tabbeddisplay")  -- Show the column as tabs and back

-- Size, in steps of window_resize_step. Only the active window changes, the others slide along.
-- J and K change the height, only inside a column with several windows.
bind("cmd + alt - h", "window step shrink")  -- Make window narrower
bind("cmd + alt - l", "window step grow")  -- Make window wider
bind("cmd + alt - j", "window vertical step grow")  -- Make window taller
bind("cmd + alt - k", "window vertical step shrink")  -- Make window shorter
bind("alt - r", "window resize")  -- Half or full width
bind("alt - 0", "window balance")  -- Same width for all columns
bind("alt - m", "window fullwidth")  -- Full width and back
bind("alt - f", "window manage")  -- Float window and back
bind("alt - c", "window center")  -- Centre window

-- Virtual workspaces
bind("alt - o", "overview")  -- Overview of all workspaces
bind("alt - 1", "window virtualnum 1")  -- Go to workspace 1
bind("alt - 2", "window virtualnum 2")  -- Go to workspace 2
bind("alt - 3", "window virtualnum 3")  -- Go to workspace 3
bind("alt - 4", "window virtualnum 4")  -- Go to workspace 4
bind("alt - 5", "window virtualnum 5")  -- Go to workspace 5
bind("alt - 6", "window virtualnum 6")  -- Go to workspace 6
bind("shift + alt - 1", "window virtualsendnum 1")  -- Send window to workspace 1
bind("shift + alt - 2", "window virtualsendnum 2")  -- Send window to workspace 2
bind("shift + alt - 3", "window virtualsendnum 3")  -- Send window to workspace 3
bind("shift + alt - 4", "window virtualsendnum 4")  -- Send window to workspace 4
bind("shift + alt - 5", "window virtualsendnum 5")  -- Send window to workspace 5
bind("shift + alt - 6", "window virtualsendnum 6")  -- Send window to workspace 6
bind("ctrl + alt - 1", "window virtualmovenum 1")  -- Send window to workspace 1 and follow
bind("ctrl + alt - 2", "window virtualmovenum 2")  -- Send window to workspace 2 and follow
bind("ctrl + alt - 3", "window virtualmovenum 3")  -- Send window to workspace 3 and follow
bind("ctrl + alt - 4", "window virtualmovenum 4")  -- Send window to workspace 4 and follow
bind("ctrl + alt - 5", "window virtualmovenum 5")  -- Send window to workspace 5 and follow
bind("ctrl + alt - 6", "window virtualmovenum 6")  -- Send window to workspace 6 and follow
bind("cmd + shift - l", send_step(1))  -- Send window to next workspace
bind("cmd + shift - h", send_step(-1))  -- Send window to previous workspace

-- Apps
bind("cmd - return", run("open -na kitty"))  -- Open new kitty window
bind("alt - e", run("open -a Finder"))  -- Open Finder
bind("alt - t", toggle_app("com.apple.finder"))  -- Show or hide Finder
bind("alt - u", run("open '" .. SETTINGS .. "'"))  -- Open Rice Settings
bind("alt - w", on_desktop(HOME .. "/bin/wallpicker"))  -- Open wallpicker (on the desktop)
bind("cmd + alt - slash", on_desktop("open -n " .. SETTINGS .. " --args --page keybinds"))  -- Keybind cheatsheet (on the desktop)
bind("alt - return", "restart")  -- Restart paneru
bind("ctrl + alt - q", "quit")  -- Quit paneru
