-- Language servers: mason installs the server binaries (into %LOCALAPPDATA%\nvim-data\mason),
-- nvim-lspconfig supplies per-server defaults, mason-lspconfig enables whatever mason installed.
-- Add a server by putting its lspconfig name in ensure_installed (or install it from :Mason).
local ensure_installed = {
    "lua_ls",
}

return {
    {
        "mason-org/mason.nvim",
        lazy = false, -- cheap, and puts mason's bin dir on PATH before any server starts
        build = ":MasonUpdate",
        opts = {
            ui = { border = "rounded" },
        },
    },

    {
        "mason-org/mason-lspconfig.nvim",
        event = { "BufReadPre", "BufNewFile" },
        dependencies = {
            "mason-org/mason.nvim",
            "neovim/nvim-lspconfig",
        },
        opts = {
            ensure_installed = ensure_installed,
            automatic_enable = true, -- calls vim.lsp.enable() for every installed server
        },
        config = function(_, opts)
            -- Per-server overrides go here, before the servers are enabled.
            vim.lsp.config("lua_ls", {
                settings = {
                    Lua = {
                        workspace = { checkThirdParty = false },
                        telemetry = { enable = false },
                    },
                },
            })

            require("mason-lspconfig").setup(opts)
        end,
    },

    -- Teaches lua_ls about the Neovim API and your plugins when editing this config.
    {
        "folke/lazydev.nvim",
        ft = "lua",
        opts = {
            library = {
                { path = "${3rd}/luv/library", words = { "vim%.uv" } },
            },
        },
    },
}
