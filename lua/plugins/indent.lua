-- indent-blankline: faint dotted vertical guides at each indent level. The guide for the block the
-- cursor is in (treesitter scope) is drawn a little brighter. Colors: IblIndent / IblScope
-- in the colorschemes. Toggle with "Toggle Indent Guides" in Search Everywhere (:IBLToggle).
return {
    {
        "lukas-reineke/indent-blankline.nvim",
        main = "ibl",
        event = { "BufReadPost", "BufNewFile" },
        opts = {
            indent = { char = "┊", tab_char = "┊" }, -- dotted, so the guides stay in the background
            scope = { show_start = false, show_end = false }, -- just the brighter guide, no underlines
            exclude = { filetypes = { "neo-tree", "toggleterm", "lazy", "mason", "help", "dashboard" } },
        },
    },
}
