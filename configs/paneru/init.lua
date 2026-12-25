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
    -- The widths Opt+R goes through, as shares of the screen.
    preset_column_widths = { 0.33, 0.5, 0.66, 1.0 },
  },

  -- Every window adds 7 px of its own (rule `all`): 14 px between windows, 10 px at the edges.
  padding = { top = 3, bottom = 3, left = 3, right = 3 },

  -- No finger gestures, so the trackpad swipes of macOS keep working.
  -- Slide the strip by holding Opt and scrolling with two fingers.
  swipe = {
    continuous = false,
    scroll = { modifier = "alt", vertical_modifier = "shift" },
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

-- Moves the border between the active window and its neighbour (the one on the right, or on the
-- left when there is none in view) by a share of the screen, as cberry's resize does.
-- dir -1: to the left, 1: to the right, whichever of the two is active. Both widths change and
-- their sum stays, so the strip does not move. A window on its own gets narrower (-1) or wider (1).
local STEP, MIN_WIDTH = 0.05, 0.15
local last = {} -- where the pair is heading, for presses faster than the animation

local function move_border(dir)
  return function(ws)
    local id = ws:focused()
    if not id then return end
    local me = ws:window(id)

    local function neighbour(other)
      local w = other and ws:window(other)
      if w and w.visible and not w.floating then return w end
    end
    local near = neighbour(ws:east(id))
    -- The border is the active window's right edge when the neighbour is on the right,
    -- its left edge when the neighbour is on the left.
    local change = STEP * dir
    if not near then
      near = neighbour(ws:west(id))
      change = -change
    end

    if not near or me.floating then
      paneru.run(dir > 0 and "window step grow" or "window step shrink")
      return
    end

    local screen = ws:display_of(id).width
      - paneru.config.padding.left - paneru.config.padding.right
    local mine, theirs = me.frame.width / screen, near.frame.width / screen
    if last.id == id and last.other == near.id and os.time() - last.at <= 1 then
      mine, theirs = last.mine, last.theirs
    end

    local sum = mine + theirs
    if sum <= 2 * MIN_WIDTH then return end
    local target = math.max(MIN_WIDTH, math.min(sum - MIN_WIDTH, mine + change))
    last = { id = id, other = near.id, at = os.time(), mine = target, theirs = sum - target }
    return ws:width(near.id, sum - target):width(id, target)
  end
end

-- Focus
bind("alt - h", "window focus west")  -- Focus window left
bind("alt - j", "window focus south")  -- Focus window down
bind("alt - k", "window focus north")  -- Focus window up
bind("alt - l", "window focus east")  -- Focus window right

-- Swap
bind("shift + alt - h", "window swap west")  -- Swap window left
bind("shift + alt - j", "window swap south")  -- Swap window down
bind("shift + alt - k", "window swap north")  -- Swap window up
bind("shift + alt - l", "window swap east")  -- Swap window right

-- Columns
bind("ctrl + alt + shift - h", "window stack")  -- Put window into the column on the left
bind("ctrl + alt + shift - l", "window unstack")  -- Take window out of its column
bind("alt - s", "window tabbeddisplay")  -- Show the column as tabs and back

-- Size. J and K change the height, only inside a column with several windows.
bind("cmd + alt - h", move_border(-1))  -- Move the border between two windows left
bind("cmd + alt - l", move_border(1))  -- Move the border between two windows right
bind("cmd + alt - j", "window vertical step grow")  -- Make window taller
bind("cmd + alt - k", "window vertical step shrink")  -- Make window shorter
bind("alt - r", "window resize")  -- Next width: third, half, two thirds, full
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
bind("ctrl + alt - q", "quit")  -- Quit paneru
