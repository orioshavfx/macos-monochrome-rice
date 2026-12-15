-- Options on top of LazyVim's defaults (https://www.lazyvim.org/configuration/general).
local opt = vim.opt

opt.relativenumber = true
opt.scrolloff = 8
opt.wrap = false
-- kitty is translucent; the colorscheme leaves the background empty (see plugins/colorscheme.lua).
opt.termguicolors = true

-- Soft syntax colours in code (true) or greys only (false); see plugins/colorscheme.lua.
vim.g.rice_color_syntax = true
