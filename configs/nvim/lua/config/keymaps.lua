-- Keymaps on top of LazyVim's (https://www.lazyvim.org/keymaps). <leader> is Space.
local map = vim.keymap.set

map("i", "jk", "<Esc>", { desc = "Leave insert mode" })
map("n", "<leader>w", "<cmd>w<cr>", { desc = "Save file" })
