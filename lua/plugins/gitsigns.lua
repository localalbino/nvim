-- gitsigns: git changes in the gutter (added / changed / deleted lines) and blame.
-- The current line's blame shows as faint virtual text at the end of the line after a short pause.
--   ]h / [h          next / previous change (hunk)
--   <leader>hp       preview the hunk's diff in a float
--   <leader>hs / hr  stage / reset the hunk (also works on a visual selection)
--   <leader>hb       full commit message for the current line
--   <leader>hB       blame the whole file in a side panel
--   <leader>hd       diff the file against the index
--   <leader>tb       toggle inline line blame
return {
    {
        "lewis6991/gitsigns.nvim",
        event = { "BufReadPre", "BufNewFile" },
        opts = {
            signs = {
                add          = { text = "▎" },
                change       = { text = "▎" },
                delete       = { text = "▁" },
                topdelete    = { text = "▔" },
                changedelete = { text = "▎" },
                untracked    = { text = "┆" },
            },
            current_line_blame = true,
            current_line_blame_opts = { delay = 400, virt_text_pos = "eol" },
            current_line_blame_formatter = "    <author>, <author_time:%Y-%m-%d> · <summary>",
            preview_config = { border = "rounded" },
            on_attach = function(buf)
                local gs = require("gitsigns")
                local function map(mode, lhs, rhs, desc)
                    vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = "Git: " .. desc })
                end

                map("n", "]h", function()
                    if vim.wo.diff then return vim.cmd.normal({ "]c", bang = true }) end
                    gs.nav_hunk("next")
                end, "next hunk")
                map("n", "[h", function()
                    if vim.wo.diff then return vim.cmd.normal({ "[c", bang = true }) end
                    gs.nav_hunk("prev")
                end, "previous hunk")

                map("n", "<leader>hp", gs.preview_hunk, "preview hunk")
                map("n", "<leader>hs", gs.stage_hunk, "stage hunk")
                map("n", "<leader>hr", gs.reset_hunk, "reset hunk")
                map("v", "<leader>hs", function() gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") }) end, "stage selection")
                map("v", "<leader>hr", function() gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") }) end, "reset selection")
                map("n", "<leader>hb", function() gs.blame_line({ full = true }) end, "blame line (full commit)")
                map("n", "<leader>hB", gs.blame, "blame file")
                map("n", "<leader>hd", gs.diffthis, "diff file")
                map("n", "<leader>tb", gs.toggle_current_line_blame, "toggle inline blame")
            end,
        },
    },
}
