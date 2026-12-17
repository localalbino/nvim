-- toggleterm: a terminal panel docked at the bottom, like an IDE's terminal tab.
-- <C-\> toggles it from normal, insert or terminal mode; <leader>tt does the same.
-- <leader>cc toggles Claude Code in a right-hand split (see lua/config/claude.lua).
-- A count picks the terminal: 2<C-\> opens a second, separate one.
-- Inside the terminal, <Esc><Esc> drops to normal mode and <C-h/j/k/l> move between windows.
return {
    {
        "akinsho/toggleterm.nvim",
        version = "*",
        cmd = { "ToggleTerm", "TermExec" },
        keys = {
            { [[<C-\>]], desc = "Terminal: toggle", mode = { "n", "i", "t" } },
            { "<leader>tt", "<cmd>ToggleTerm direction=horizontal<cr>", desc = "Terminal: toggle bottom panel" },
            { "<leader>tf", "<cmd>ToggleTerm direction=float<cr>", desc = "Terminal: toggle float" },
            { "<leader>cc", function() require("config.claude").toggle() end, desc = "Claude Code: toggle split" },
        },
        opts = {
            open_mapping = [[<C-\>]],
            direction = "horizontal",
            size = function(term)
                if term.direction == "horizontal" then
                    return math.max(12, math.floor(vim.o.lines * 0.3))
                end
                return math.floor(vim.o.columns * 0.4)
            end,
            start_in_insert = true,
            persist_size = true,
            persist_mode = true,
            close_on_exit = true,
            shade_terminals = false, -- keep the firefly background instead of a darkened one
            float_opts = { border = "rounded" },
            on_open = function(term)
                local function tmap(lhs, rhs)
                    vim.keymap.set("t", lhs, rhs, { buffer = term.bufnr, silent = true })
                end
                tmap("<Esc><Esc>", [[<C-\><C-n>]])
                tmap("<C-h>", [[<C-\><C-n><C-w>h]])
                tmap("<C-j>", [[<C-\><C-n><C-w>j]])
                tmap("<C-k>", [[<C-\><C-n><C-w>k]])
                tmap("<C-l>", [[<C-\><C-n><C-w>l]])
                vim.wo[term.window].number = false
                vim.wo[term.window].relativenumber = false
                vim.wo[term.window].signcolumn = "no"
            end,
        },
    },
}
