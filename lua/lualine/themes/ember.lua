-- Lualine theme for the ember colorscheme. Mode colors mirror the syntax accents.
package.loaded["ember.palette"] = nil
local c = require("ember.palette")

local function mode(accent)
    return {
        a = { fg = c.bg_dark, bg = accent, gui = "bold" },
        b = { fg = accent, bg = c.bg_visual },
        c = { fg = c.fg_dim, bg = c.bg_alt },
    }
end

return {
    normal   = mode(c.orange),
    insert   = mode(c.green),
    visual   = mode(c.pink),
    replace  = mode(c.red),
    command  = mode(c.gold),
    terminal = mode(c.peach),
    inactive = {
        a = { fg = c.comment, bg = c.bg_dark, gui = "bold" },
        b = { fg = c.comment, bg = c.bg_dark },
        c = { fg = c.comment, bg = c.bg_dark },
    },
}
