-- Lualine theme for the dragonfly colorscheme: "stealth" style, dark blocks that step darker
-- toward the middle, with only the mode name in color. Normal mode uses the UI accent.
package.loaded["dragonfly.palette"] = nil
local c = require("dragonfly.palette")

local function mode(accent)
    return {
        a = { fg = accent, bg = c.bg_alt, gui = "bold" }, -- mode: colored text on the lightest block
        b = { fg = c.fg_dim, bg = c.bg_float }, -- branch, diff, diagnostics: one step darker
        c = { fg = c.comment, bg = c.bg_dark }, -- filename, middle fill: darkest
    }
end

return {
    normal   = mode(c.accent),
    insert   = mode(c.green),
    visual   = mode(c.blue),
    replace  = mode(c.red),
    command  = mode(c.pink),
    terminal = mode(c.cyan),
    inactive = {
        a = { fg = c.comment, bg = c.bg_dark, gui = "bold" },
        b = { fg = c.comment, bg = c.bg_dark },
        c = { fg = c.comment, bg = c.bg_dark },
    },
}
