return {
    {
        "nvim-lualine/lualine.nvim",
        dependencies = { "nvim-tree/nvim-web-devicons" }, -- file icons (needs a Nerd Font)
        event = "VeryLazy",
        opts = {
            options = {
                -- Set in config below: matches the active colorscheme (lua/lualine/themes/<name>.lua)
                globalstatus = true, -- one status bar across all splits
                -- straight edges instead of powerline arrows
                section_separators = { left = "", right = "" }, -- colored blocks meet flush
                component_separators = { left = "│", right = "│" }, -- thin bar between items in a section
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
                lualine_y = {}, -- drop the default "progress" (% through the file)
            },
        },
        config = function(_, opts)
            -- Use the lualine theme named like the colorscheme (firefly, dragonfly, ...), else "auto"
            local function theme()
                local name = vim.g.colors_name or ""
                local found = #vim.api.nvim_get_runtime_file("lua/lualine/themes/" .. name .. ".lua", false) > 0
                return found and name or "auto"
            end
            opts.options.theme = theme()
            require("lualine").setup(opts)

            -- Switching colorschemes (:colorscheme dragonfly) re-themes the statusline too
            vim.api.nvim_create_autocmd("ColorScheme", {
                callback = function()
                    opts.options.theme = theme()
                    require("lualine").setup(opts)
                end,
            })
        end,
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
