-- Leader keys must be set before lazy.nvim loads so plugin mappings pick them up.
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

require("config.options")
require("config.lsp")
require("config.lazy")

vim.cmd.colorscheme("ember") -- colors/ember.lua, palette in lua/ember/palette.lua
