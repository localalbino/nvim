-- Claude Code in a vertical split on the right, running in the current working directory.
-- One session per cwd: toggling hides/shows it without killing the conversation, and after
-- :cd elsewhere a fresh session starts there (the old one stays alive in the background).
local M = {}

local terms = {}

function M.toggle()
    local cwd = vim.fn.getcwd()
    local term = terms[cwd]
    if not term then
        term = require("toggleterm.terminal").Terminal:new({
            cmd = "claude",
            dir = cwd,
            direction = "vertical",
            display_name = "Claude Code",
            hidden = true, -- keep it out of <C-\> / :TermSelect numbering
            close_on_exit = true,
            on_open = function(t)
                -- No <Esc><Esc> mapping here: Claude uses Esc itself (interrupt / rewind).
                -- Leave terminal mode with <C-\><C-n>; <C-h> jumps back to the editor on the left.
                vim.keymap.set("t", "<C-h>", [[<C-\><C-n><C-w>h]], { buffer = t.bufnr, silent = true })
                vim.wo[t.window].number = false
                vim.wo[t.window].relativenumber = false
                vim.wo[t.window].signcolumn = "no"
                vim.cmd("startinsert")
            end,
            on_exit = function() terms[cwd] = nil end,
        })
        terms[cwd] = term
    end
    term:toggle()
end

return M
