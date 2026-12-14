local opt = vim.opt

opt.number = true
opt.relativenumber = false
opt.colorcolumn = "120"
opt.signcolumn = "yes" -- always reserve space for diagnostic signs so text doesn't shift
opt.cursorline = true -- highlight the line the cursor is on
opt.statuscolumn = "%!v:lua.require'config.statuscolumn'.render()" -- bar at the left edge of the current line

-- Indentation: 4 spaces, never tab characters
opt.expandtab = true
opt.tabstop = 4
opt.shiftwidth = 4
opt.softtabstop = 4
opt.smartindent = true

-- lualine shows the mode, so hide the built-in "-- INSERT --" message
opt.showmode = false
