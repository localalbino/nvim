-- Custom gutter: a bar at the far left edge of the cursor line, then signs and the number.
--   other lines:    [signs] 41 text
--   cursor line:   ▎[signs] 42 text   (whole row tinted by CursorLine*)
local M = {}

M.marker = "▎"

-- Colorschemes may define CursorLineMarker; otherwise fall back to CursorLineNr.
-- Re-applied on ColorScheme because :colorscheme clears highlight groups.
local function set_marker_hl()
    vim.api.nvim_set_hl(0, "CursorLineMarker", { link = "CursorLineNr", default = true })
end
set_marker_hl()
vim.api.nvim_create_autocmd("ColorScheme", { callback = set_marker_hl })

function M.render()
    local win = vim.g.statusline_winid
    if not vim.wo[win].number then
        return "%s" -- e.g. floating windows and special buffers: signs only
    end

    local buf = vim.api.nvim_win_get_buf(win)
    local width = math.max(vim.wo[win].numberwidth - 1, #tostring(vim.api.nvim_buf_line_count(buf)))
    local is_cursor = vim.v.lnum == vim.api.nvim_win_get_cursor(win)[1]
    local first_row = vim.v.virtnum == 0 -- false for wrapped continuations / virtual lines
    local num = first_row and tostring(vim.v.lnum) or ""
    num = string.rep(" ", width - #num) .. num

    if is_cursor then
        return "%#CursorLineMarker#" .. M.marker .. "%s%#CursorLineNr# " .. num .. " "
    end
    return "%#LineNr# %s%#LineNr# " .. num .. " "
end

return M
