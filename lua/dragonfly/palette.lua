-- Palette for the dragonfly colorscheme: dark blue-violet base with cool purples and blues,
-- plus soft yellow and green for contrast. Edit freely; `:colorscheme dragonfly` re-reads this file.
-- To recolor a kind of syntax, change its role at the bottom rather than the hue itself.
local c = {
    -- Backgrounds (dark gray with a faint blue-violet tint, darkest → lightest)
    bg_dark   = "#0e0e13", -- statusline/tabline fill, sidebars
    bg        = "#131319", -- editor background
    bg_float  = "#18181f", -- floats, popup menus
    bg_alt    = "#1d1d26", -- color column, folds, statusline
    bg_cursor = "#1a202b", -- cursor line: bg with ~8% of the blue function color, to tie it to the cursor marker
    bg_visual = "#2b2b3a", -- selection
    bg_search = "#2e3a5c", -- search matches

    -- Foregrounds (faintly cool grays so text sits with the cool accents)
    fg        = "#cfd1e2", -- variables, plain text
    property  = "#c3c8f2", -- fields, properties, attributes (periwinkle)
    param     = "#dfe0ee", -- parameters (italic)
    fg_dim    = "#9b9db3", -- operators, punctuation
    fg_gutter = "#4f5166", -- line numbers, non-text
    comment   = "#6d7089",
    border    = "#2a2b38",
    indent    = "#1f1f29", -- indent guides: halfway between bg and border

    -- Accents: cool and vivid; the dark background keeps them from feeling loud
    purple    = "#b48cff",
    blue      = "#6cb6ff",
    cyan      = "#7fd8e6", -- escapes, regex, builtins, macros, git renamed, terminal mode
    pink      = "#f09cc8", -- numbers, constants
    yellow    = "#f5d27a", -- softened from firefly's #ffcb47
    green     = "#a4dc5a",
    red       = "#ff6b7f", -- errors, deletions
    orange    = "#ffa877", -- warnings

    -- Diff backgrounds
    diff_add    = "#1c3321",
    diff_change = "#1f2a45",
    diff_delete = "#3f1d26",
}

-- Roles: what each kind of syntax is drawn in.
c.keyword = c.purple
c.func    = c.blue
c.type    = c.yellow
c.number  = c.pink -- numbers, booleans, constants
c.string  = c.green
c.accent  = c.purple -- UI highlights: cursor line number, titles, fuzzy matches, lualine normal mode

return c
