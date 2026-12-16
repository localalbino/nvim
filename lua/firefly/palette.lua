-- Palette for the firefly colorscheme: dark neutral gray base with warm, saturated syntax
-- colors. Edit freely; `:colorscheme firefly` re-reads this file.
-- To recolor a kind of syntax, change its role at the bottom rather than the hue itself.
local c = {
    -- Backgrounds (dark neutral gray, darkest → lightest)
    bg_dark   = "#0e0f11", -- statusline/tabline fill, sidebars
    bg        = "#131416", -- editor background
    bg_float  = "#18191c", -- floats, popup menus
    bg_alt    = "#1d1e21", -- color column, folds, statusline
    bg_cursor = "#251f19", -- cursor line: bg with ~8% of the orange accent, to tie it to the cursor marker
    bg_visual = "#2e2f33", -- selection
    bg_search = "#4f4330", -- search matches

    -- Foregrounds (faintly warm grays so text sits with the warm accents)
    fg        = "#d8d1c4", -- variables, plain text
    property  = "#ecd1a0", -- fields, properties, attributes (sand)
    param     = "#e6decf", -- parameters (italic)
    fg_dim    = "#a8a093", -- operators, punctuation
    fg_gutter = "#57524b", -- line numbers, non-text
    comment   = "#78726a",
    border    = "#2a2c31",
    indent    = "#1f2024", -- indent guides: halfway between bg and border

    -- Accents: warm and vivid; the dark background keeps them from feeling loud
    red       = "#ff6459", -- errors, deletions
    orange    = "#ff9a3c", -- warnings
    yellow    = "#ffcb47",
    green     = "#a4dc5a",
    pink      = "#e597b6", -- dusty pink, toned down from #ff7eb6
    peach     = "#ffb487", -- escapes, regex, builtins, macros, git renamed, terminal mode
    -- No blue or aqua on purpose: links, info and directories use peach, sand and yellow instead.

    -- Diff backgrounds
    diff_add    = "#1c3321",
    diff_change = "#352c1b",
    diff_delete = "#3f1d20",
}

-- Roles: what each kind of syntax is drawn in.
c.keyword = c.red
c.func    = c.orange
c.type    = c.yellow
c.number  = c.pink -- numbers, booleans, constants
c.string  = c.green
c.accent  = c.orange -- UI highlights: cursor line number, titles, fuzzy matches, lualine normal mode

return c
