-- Greys only, matched to kitty's Monochrome theme (configs/kitty/current-theme.conf).
--
-- lackluster.nvim is already almost grey. Code gets soft syntax colours (below); everything else
-- uses greys from the kitty palette.
--
-- The background is left empty ("none"): nvim then draws on kitty's own translucent background.
-- With a solid nvim background, the cells it fills and kitty's padding and leftover space around
-- the grid (kitty.conf window_padding_width 22) have different colours, and a frame shows around nvim.
local grey = {
  fg = "#cfcfcf", -- kitty foreground
  bright = "#ffffff", -- color15
  light = "#b8b8b8", -- color14
  mid = "#a0a0a0", -- color9
  dim = "#8f8f8f", -- color12
  muted = "#6e6e6e", -- color2
  dark = "#5a5a5a", -- color8
  panel = "#1a1a1a", -- inactive tab background
  base = "#0c0c0c", -- kitty background
}

-- Syntax colours: soft, low-saturation hues that sit with the greys. The UI (status line, menus,
-- borders, line numbers) stays grey either way. Set vim.g.rice_color_syntax = false in
-- lua/config/options.lua for greys only.
local hue = {
  sage = "#a8b88a", -- strings
  sand = "#c2a382", -- builtins, numbers
  wheat = "#c2b07a", -- escapes, constants
  teal = "#8fb3b3", -- types
  steel = "#8fa8c2", -- functions
  lavender = "#a3a3c2", -- keywords
  rose = "#c29a9a", -- return, throw
  coral = "#d08a8a", -- errors
}

local function accents(color_syntax)
  return color_syntax
    and {
      lack = grey.light,
      luster = grey.fg,
      orange = hue.sand,
      yellow = hue.wheat,
      green = hue.sage,
      blue = hue.steel,
      red = hue.coral,
    }
  or {
    lack = grey.light,
    luster = grey.fg,
    orange = grey.mid,
    yellow = grey.light,
    green = grey.dim,
    blue = grey.mid,
    red = grey.bright,
  }
end

local function syntax(color_syntax)
  return color_syntax
    and {
      string = hue.sage,
      string_escape = hue.wheat,
      comment = grey.dark,
      builtin = hue.sand,
      type = hue.teal,
      keyword = hue.lavender,
      keyword_return = hue.rose,
      keyword_exception = hue.rose,
    }
  or { comment = grey.dark }
end

return {
  {
    "slugbyte/lackluster.nvim",
    lazy = false,
    priority = 1000,
    -- A function, so vim.g.rice_color_syntax from options.lua is read when the plugin is set up.
    opts = function()
      local color_syntax = vim.g.rice_color_syntax ~= false
      return {
      tweak_color = accents(color_syntax),
      tweak_syntax = syntax(color_syntax),
      tweak_background = {
        normal = "none",
        telescope = "none",
        -- Completion menus and popups keep a solid panel so they stay readable on the translucent window.
        menu = grey.panel,
        popup = grey.panel,
      },
      tweak_highlight = {
        -- Errors stand out by weight, not colour.
        DiagnosticError = { overwrite = false, bold = true },
      },
      }
    end,
  },
  {
    "LazyVim/LazyVim",
    opts = { colorscheme = "lackluster" },
  },
}
