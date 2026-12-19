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

-- Quitting with unsaved changes (:q, :qa, :e other-file, ...) asks Save / Discard / Cancel instead of failing with E37
opt.confirm = true

-- No swap files: no .swp clutter and no "swap file already exists" prompts (E325)
opt.swapfile = false

-- Sync yank/delete/paste with the system clipboard (+ register)
opt.clipboard = "unnamedplus"

-- No dedicated command-line row: typing ":" draws the command line over the statusline instead.
-- ui2 (Neovim's new built-in message/cmdline UI, still experimental) makes this work cleanly:
-- the cmdline overlays rather than resizing windows, and messages pop up in a small float
-- (bottom right) that fades out, instead of "Press ENTER" prompts. g< shows message history.
opt.cmdheight = 0
require("vim._core.ui2").enable({
    msg = { targets = "msg" },
})

-- Windows: use PowerShell instead of cmd.exe for :terminal, toggleterm and :! commands.
-- Prefers PowerShell 7 (pwsh) when installed, otherwise Windows PowerShell 5.1.
-- Flags follow :help shell-powershell so :! output, redirection and exit codes work.
if vim.fn.has("win32") == 1 then
    local pwsh = vim.fn.executable("pwsh") == 1
    opt.shell = pwsh and "pwsh" or "powershell"
    opt.shellcmdflag = "-NoLogo -NonInteractive -ExecutionPolicy RemoteSigned -Command "
        .. "[Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new();"
        .. "$PSDefaultParameterValues['Out-File:Encoding']='utf8';"
        -- $PSStyle and Remove-Alias only exist in PowerShell 7
        .. (pwsh and "$PSStyle.OutputRendering='plaintext';Remove-Alias -Force -ErrorAction SilentlyContinue tee;" or "")
    opt.shellredir = '2>&1 | %%{ "$_" } | Out-File %s; exit $LastExitCode'
    opt.shellpipe = '2>&1 | %%{ "$_" } | tee %s; exit $LastExitCode'
    opt.shellquote = ""
    opt.shellxquote = ""
end
