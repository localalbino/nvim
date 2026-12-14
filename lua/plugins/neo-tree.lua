-- neo-tree: sidebar file explorer with git status, diagnostics and a floating mode.
-- <leader>e toggles the sidebar, <leader>E reveals the current file, <leader>o opens a float.
return {
    {
        "nvim-neo-tree/neo-tree.nvim",
        branch = "v3.x",
        dependencies = {
            "nvim-lua/plenary.nvim",
            "nvim-tree/nvim-web-devicons",
            "MunifTanjim/nui.nvim",
        },
        cmd = "Neotree",
        keys = {
            { "<leader>e", "<cmd>Neotree toggle left<cr>", desc = "Explorer: toggle" },
            { "<leader>E", "<cmd>Neotree reveal left<cr>", desc = "Explorer: reveal current file" },
            { "<leader>o", "<cmd>Neotree toggle float<cr>", desc = "Explorer: float" },
            { "<leader>gs", "<cmd>Neotree toggle git_status float<cr>", desc = "Explorer: git status" },
        },
        -- Take over when nvim is started on a directory (`nvim .`), replacing netrw.
        init = function()
            vim.api.nvim_create_autocmd("BufEnter", {
                group = vim.api.nvim_create_augroup("user_neotree_start", { clear = true }),
                desc = "Open neo-tree instead of netrw for directories",
                callback = function(args)
                    local path = vim.api.nvim_buf_get_name(args.buf)
                    local stat = path ~= "" and (vim.uv or vim.loop).fs_stat(path)
                    if stat and stat.type == "directory" then
                        vim.api.nvim_del_augroup_by_name("user_neotree_start")
                        require("neo-tree")
                    end
                end,
            })
        end,
        opts = {
            close_if_last_window = true,
            popup_border_style = "rounded",
            enable_git_status = true,
            enable_diagnostics = true,
            window = {
                width = 32,
                mappings = {
                    ["<space>"] = "none", -- keep <leader> free inside the tree
                    ["l"] = "open",
                    ["h"] = "close_node",
                    ["P"] = { "toggle_preview", config = { use_float = true } },
                },
            },
            filesystem = {
                follow_current_file = { enabled = true }, -- highlight the file you're editing
                use_libuv_file_watcher = true, -- refresh on external changes
                hijack_netrw_behavior = "open_current",
                filtered_items = {
                    hide_dotfiles = false,
                    hide_gitignored = true,
                    never_show = { ".git" },
                },
            },
            default_component_configs = {
                indent = { with_expanders = true },
                git_status = {
                    symbols = {
                        added = "", modified = "", -- already shown by name color
                        deleted = "✖", renamed = "󰁕", untracked = "", ignored = "",
                        unstaged = "󰄱", staged = "", conflict = "",
                    },
                },
            },
        },
    },
}
