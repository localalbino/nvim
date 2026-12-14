-- vim.ui.select as a small telescope dropdown, used by code actions, LSP prompts and the
-- Search Everywhere actions (indentation, line endings, confirmations, ...).
-- Installed from the telescope spec's init; telescope itself loads on first use.
local M = {}

function M.select(items, opts, on_choice)
    opts = opts or {}
    local pickers = require("telescope.pickers")
    local finders = require("telescope.finders")
    local conf = require("telescope.config").values
    local actions = require("telescope.actions")
    local action_state = require("telescope.actions.state")
    local themes = require("telescope.themes")

    local fmt = opts.format_item or tostring
    local indexed = {}
    for i, item in ipairs(items) do indexed[i] = { idx = i, item = item, text = fmt(item) } end

    local answered = false
    local function answer(item, idx)
        if answered then return end
        answered = true
        vim.schedule(function() on_choice(item, idx) end)
    end

    pickers.new(themes.get_dropdown({ layout_config = { width = 0.5, height = math.min(#items + 4, 20) } }), {
        prompt_title = (opts.prompt or "Select"):gsub(":%s*$", ""),
        finder = finders.new_table({
            results = indexed,
            entry_maker = function(e) return { value = e, display = e.text, ordinal = e.text } end,
        }),
        sorter = conf.generic_sorter({}),
        attach_mappings = function(prompt_bufnr)
            actions.select_default:replace(function()
                local sel = action_state.get_selected_entry()
                actions.close(prompt_bufnr)
                if sel then answer(sel.value.item, sel.value.idx) else answer(nil, nil) end
            end)
            actions.close:enhance({ post = function() answer(nil, nil) end })
            return true
        end,
    }):find()
end

return M
