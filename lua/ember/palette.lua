-- Ember palette: shared by the colorscheme (colors/ember.lua) and lualine theme.
return {
    -- Backgrounds (neutral dark gray)
    bg        = "#101012",
    bg_dark   = "#09090a",
    bg_alt    = "#18181b", -- colorcolumn, statusline middle section
    bg_cursor = "#232328", -- current line highlight (text area + gutter)
    bar       = "#5e5e68", -- left-edge bar on the current line (lighter gray of the bg)
    bg_float  = "#151517",
    bg_visual = "#34343a",
    bg_search = "#4a3a2a",
    border    = "#2a2a2e",

    -- Foregrounds
    fg        = "#e6ddd4", -- variables, plain text
    fg_dim    = "#a99d92", -- operators, punctuation
    fg_gutter = "#55555a", -- line numbers
    comment   = "#7d716a",

    -- Syntax accents
    red       = "#eb3d3d", -- keywords
    gold      = "#e0b046", -- types
    orange    = "#f2843c", -- functions (between red and gold)
    green     = "#a3c66a", -- strings
    pink      = "#f48fb1", -- numbers, booleans
    peach     = "#f2a66e", -- constants (between orange and gold)
    tan       = "#dcc3a8", -- properties / fields (between fg and peach)
    sand      = "#ecd3b8", -- parameters
    wheat     = "#e3cc94", -- modules / namespaces / attributes (pale gold)
    coral     = "#f2706a", -- builtins like self/this, macros (softened red)

    -- UI / diagnostics
    blue      = "#7fb4ca",
    teal      = "#8fc4a8",
    diff_add    = "#2a3324",
    diff_change = "#3a3222",
    diff_delete = "#3e2426",
}
