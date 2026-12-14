return {
    {
        "nvim-lualine/lualine.nvim",
        dependencies = { "nvim-tree/nvim-web-devicons" }, -- file icons (needs a Nerd Font)
        event = "VeryLazy",
        opts = {
            options = {
                theme = "ember", -- lua/lualine/themes/ember.lua
                globalstatus = true, -- one status bar across all splits
            },
        },
    },
}
