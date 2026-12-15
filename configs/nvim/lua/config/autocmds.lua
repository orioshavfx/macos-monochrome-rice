-- Autocommands on top of LazyVim's (https://www.lazyvim.org/configuration/general).

-- Keep every full-window background empty, whatever the colour scheme sets, so kitty's translucent
-- background shows through edge to edge and no frame appears around nvim (see plugins/colorscheme.lua).
local transparent = {
  "Normal", "NormalNC", "SignColumn", "FoldColumn", "LineNr", "CursorLineNr", "EndOfBuffer",
  "StatusLine", "StatusLineNC", "WinBar", "WinBarNC", "TabLineFill",
  "SnacksDashboardNormal", "NeoTreeNormal", "NeoTreeNormalNC",
}

local function clear_backgrounds()
  for _, group in ipairs(transparent) do
    local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
    hl.bg = nil
    hl.ctermbg = nil
    vim.api.nvim_set_hl(0, group, hl)
  end
end

vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("rice_transparent", { clear = true }),
  callback = clear_backgrounds,
})
clear_backgrounds()
