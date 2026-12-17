return {
    {
        "saghen/blink.cmp",
        version = "1.*", -- release tags ship a prebuilt Windows binary for the fuzzy matcher
        event = { "InsertEnter", "CmdlineEnter" },
        dependencies = { "rafamadriz/friendly-snippets" },
        opts = {
            -- default preset: <C-space> open, <C-y> accept, <C-n>/<C-p> or <Up>/<Down> select,
            -- <C-e> close, <Tab>/<S-Tab> jump through snippet placeholders
            -- <CR> also accepts; with no menu open it falls back to a normal newline (autopairs included)
            keymap = {
                preset = "default",
                ["<CR>"] = { "accept", "fallback" },
            },
            appearance = { nerd_font_variant = "mono" },
            completion = {
                documentation = { auto_show = true, auto_show_delay_ms = 300 },
                menu = { border = "rounded" },
            },
            signature = { enabled = true },
            sources = {
                default = { "lazydev", "lsp", "path", "snippets", "buffer" },
                per_filetype = { gitignore = { "gitignore", "buffer" } },
                providers = {
                    lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 },
                    gitignore = { name = "Files", module = "config.gitignore_source", score_offset = 50 },
                },
            },
            fuzzy = { implementation = "prefer_rust_with_warning" },
        },
    },
}
