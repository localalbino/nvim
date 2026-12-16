-- Leader keys must be set before lazy.nvim loads so plugin mappings pick them up.
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

require("config.options")
require("config.keymaps")
require("config.lsp")
require("config.doc_highlight") -- before plugins, so the injection queries can use it
require("config.lazy")

-- Last-used colorscheme (default firefly); switching schemes saves the choice for next start
require("config.colorscheme").setup()
