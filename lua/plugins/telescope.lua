-- Telescope: fuzzy finder, plus a JetBrains-style "Search Everywhere" built on it
-- (lua/config/search_everywhere.lua). Inside Search Everywhere, <Tab>/<S-Tab> cycle the tabs
-- All -> Files -> Symbols -> Text -> Actions, carrying the typed query along.
-- Named actions ("Terminal", "Code Actions", "Change Colorscheme", ...) live in lua/config/actions.lua.
local function se(tab)
    return function() require("config.search_everywhere").open(tab) end
end

local function builtin(name, opts)
    return function() require("telescope.builtin")[name](opts) end
end

return {
    {
        "nvim-telescope/telescope.nvim",
        dependencies = {
            "nvim-lua/plenary.nvim",
            "nvim-tree/nvim-web-devicons",
            {
                -- Native fzf sorter: much faster on big lists. Compiled with make + gcc on install.
                "nvim-telescope/telescope-fzf-native.nvim",
                -- gcc's own bin dir goes first on PATH: other toolchains on PATH (Git's mingw64)
                -- ship clashing DLLs that make MSYS2's gcc fail silently.
                build = function(plugin)
                    local gcc = vim.fn.exepath("gcc")
                    local path = vim.env.PATH
                    if gcc ~= "" then path = vim.fs.dirname(gcc) .. ";" .. path end
                    local res = vim.system({ "make" }, { cwd = plugin.dir, env = { PATH = path } }):wait()
                    if res.code ~= 0 then error("fzf-native build failed:\n" .. (res.stdout or "") .. (res.stderr or "")) end
                end,
                cond = function() return vim.fn.executable("make") == 1 end,
            },
        },
        cmd = { "Telescope", "SearchEverywhere" },
        init = function()
            -- Prompts (code actions, Search Everywhere actions) open in a telescope dropdown.
            ---@diagnostic disable-next-line: duplicate-set-field
            vim.ui.select = function(...) return require("config.ui_select").select(...) end
        end,
        keys = {
            -- No double-<Shift> in a terminal (Shift alone isn't a key), so <leader><leader> stands in.
            { "<leader><leader>", se("All"), desc = "Search Everywhere" },
            { "<leader>sf", se("Files"), desc = "Search: files" },
            { "<leader>ss", se("Symbols"), desc = "Search: symbols (workspace)" },
            { "<leader>sg", se("Text"), desc = "Search: text (live grep)" },
            { "<leader>sa", se("Actions"), desc = "Search: actions (commands & keymaps)" },
            { "<leader>sb", builtin("buffers", { sort_mru = true, ignore_current_buffer = true }), desc = "Search: buffers" },
            { "<leader>sr", builtin("oldfiles", { only_cwd = true }), desc = "Search: recent files" },
            { "<leader>sw", builtin("grep_string"), mode = { "n", "x" }, desc = "Search: word / selection" },
            { "<leader>s/", builtin("current_buffer_fuzzy_find"), desc = "Search: in current buffer" },
            { "<leader>sd", builtin("diagnostics"), desc = "Search: diagnostics" },
            { "<leader>sh", builtin("help_tags"), desc = "Search: help" },
            { "<leader>sk", builtin("keymaps"), desc = "Search: keymaps" },
            { "<leader>s.", builtin("resume"), desc = "Search: resume last" },
        },
        config = function()
            local telescope = require("telescope")
            telescope.setup({
                defaults = {
                    prompt_prefix = "   ",
                    selection_caret = " ",
                    entry_prefix = "  ",
                    sorting_strategy = "ascending",
                    layout_strategy = "horizontal",
                    layout_config = {
                        prompt_position = "top",
                        width = 0.9,
                        height = 0.85,
                        horizontal = { preview_width = 0.5 },
                    },
                    path_display = { "filename_first" },
                    file_ignore_patterns = { "%.git[/\\]" },
                    mappings = {
                        i = {
                            ["<Esc>"] = "close", -- one <Esc> closes, like the IDE popup
                            ["<C-j>"] = "move_selection_next",
                            ["<C-k>"] = "move_selection_previous",
                        },
                    },
                },
                pickers = {
                    find_files = {
                        find_command = { "fd", "--type", "f", "--hidden", "--exclude", ".git", "--color", "never" },
                    },
                    live_grep = {
                        additional_args = { "--hidden", "--glob", "!.git" },
                    },
                },
            })
            pcall(telescope.load_extension, "fzf")

            vim.api.nvim_create_user_command("SearchEverywhere", function(args)
                require("config.search_everywhere").open(args.args ~= "" and args.args or "All")
            end, {
                nargs = "?",
                desc = "Search Everywhere (All/Files/Symbols/Text/Actions)",
                complete = function() return require("config.search_everywhere").tabs end,
            })
        end,
    },
}
