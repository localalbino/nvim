-- General editor keymaps (plugin-specific ones live with their plugin spec).
--
-- Window navigation, instead of <C-w>h/j/k/l:
--   <C-h/j/k/l>          move to the split in that direction (same keys work in toggleterm)
-- <C-l> also replaces the built-in "redraw screen"; :redraw still does that.

local map = vim.keymap.set

map("n", "<C-h>", "<C-w>h", { desc = "Window: focus left" })
map("n", "<C-j>", "<C-w>j", { desc = "Window: focus below" })
map("n", "<C-k>", "<C-w>k", { desc = "Window: focus above" })
map("n", "<C-l>", "<C-w>l", { desc = "Window: focus right" })
