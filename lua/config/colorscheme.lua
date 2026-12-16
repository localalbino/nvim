-- Remember the last colorscheme across restarts: whatever you switch to (picker, :colorscheme, ...)
-- is saved to a file in Neovim's data folder and loaded on the next start.
-- The file is outside this config, so switching schemes doesn't leave the git repo dirty.
local M = {}

local default = "firefly" -- used on first start, or if the saved scheme no longer exists
local file = vim.fn.stdpath("data") .. "/colorscheme.txt"

local function saved()
    local f = io.open(file, "r")
    if not f then
        return nil
    end
    local name = vim.trim(f:read("*a") or "")
    f:close()
    return name ~= "" and name or nil
end

function M.setup()
    local name = saved() or default
    if not pcall(vim.cmd.colorscheme, name) then
        vim.cmd.colorscheme(default)
    end

    -- The picker's live preview fires this for every scheme browsed, but the last event wins:
    -- confirming saves the pick, cancelling restores (and saves) the scheme you started with.
    vim.api.nvim_create_autocmd("ColorScheme", {
        callback = function(args)
            if args.match == "" or args.match == saved() then
                return
            end
            local f = io.open(file, "w")
            if f then
                f:write(args.match)
                f:close()
            end
        end,
    })
end

return M
