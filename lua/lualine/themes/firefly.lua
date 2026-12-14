-- Lualine theme for the firefly colorscheme. Normal mode uses the UI accent.
package.loaded["firefly.palette"] = nil
local c = require("firefly.palette")

local function mode(accent)
    return {
        a = { fg = c.bg_dark, bg = accent, gui = "bold" },
        b = { fg = accent, bg = c.bg_visual },
        c = { fg = c.fg_dim, bg = c.bg_alt },
    }
end

return {
    normal   = mode(c.accent),
    insert   = mode(c.green),
    visual   = mode(c.yellow),
    replace  = mode(c.red),
    command  = mode(c.pink),
    terminal = mode(c.peach),
    inactive = {
        a = { fg = c.comment, bg = c.bg_dark, gui = "bold" },
        b = { fg = c.comment, bg = c.bg_dark },
        c = { fg = c.comment, bg = c.bg_dark },
    },
}
