return {
    {
        "nvim-lualine/lualine.nvim",
        dependencies = { "nvim-tree/nvim-web-devicons" }, -- file icons (needs a Nerd Font)
        event = "VeryLazy",
        opts = {
            options = {
                theme = "firefly", -- lua/lualine/themes/firefly.lua
                globalstatus = true, -- one status bar across all splits
            },
            sections = {
                -- cmdheight=0 hides the built-in "recording @q" message, so show it here
                lualine_x = {
                    {
                        function()
                            return "recording @" .. vim.fn.reg_recording()
                        end,
                        cond = function()
                            return vim.fn.reg_recording() ~= ""
                        end,
                    },
                    "encoding",
                    {
                        "fileformat",
                        -- line endings as text instead of OS logos
                        symbols = { unix = "lf", dos = "crlf", mac = "cr" },
                    },
                    "filetype",
                },
            },
        },
        init = function()
            -- refresh lualine as soon as recording starts/stops
            vim.api.nvim_create_autocmd({ "RecordingEnter", "RecordingLeave" }, {
                callback = function()
                    vim.schedule(function()
                        require("lualine").refresh()
                    end)
                end,
            })
        end,
    },
}
