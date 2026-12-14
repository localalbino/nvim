-- Bootstrap lazy.nvim
-- On Windows, stdpath("data") resolves to %LOCALAPPDATA%\nvim-data
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = {
    -- Every file in lua/plugins/ returning a spec table is loaded automatically.
    { import = "plugins" },
  },
  install = { colorscheme = { "firefly" } },
  checker = { enabled = true, notify = false }, -- check for updates quietly
  change_detection = { notify = false },
})
