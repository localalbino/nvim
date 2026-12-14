-- JetBrains-style "Search Everywhere" on top of telescope.
--
-- Tabs (cycle with <Tab>/<S-Tab>; the typed query carries over):
--   All      open buffers, recent files, project files, symbols in the current buffer,
--            named actions, commands and described keymaps, in one fuzzy list
--   Files    project files (find_files)
--   Symbols  LSP workspace symbols (treesitter symbols of the buffer when no LSP is attached)
--   Text     live grep across the project
--   Actions  named actions (lua/config/actions.lua: "Terminal", "Code Actions",
--            "Change Colorscheme", ...), then commands and described keymaps
local M = {}

M.tabs = { "All", "Files", "Symbols", "Text", "Actions" }

local MAX_FILES = 50000
local ns = vim.api.nvim_create_namespace("search_everywhere")

local function tab_title(active)
    local parts = {}
    for _, name in ipairs(M.tabs) do
        parts[#parts + 1] = name == active and ("[" .. name .. "]") or name
    end
    return table.concat(parts, "   ") .. "      <Tab> / <S-Tab>"
end

local function tab_mappings(active)
    return function(prompt_bufnr, map)
        local actions = require("telescope.actions")
        local action_state = require("telescope.actions.state")
        local function switch(delta)
            return function()
                local query = action_state.get_current_line()
                actions.close(prompt_bufnr)
                local idx = 1
                for i, name in ipairs(M.tabs) do
                    if name == active then idx = i end
                end
                local next_tab = M.tabs[(idx - 1 + delta) % #M.tabs + 1]
                vim.schedule(function() M.open(next_tab, query) end)
            end
        end
        for _, mode in ipairs({ "i", "n" }) do
            map(mode, "<Tab>", switch(1))
            map(mode, "<S-Tab>", switch(-1))
        end
        return true
    end
end

-- Sources --------------------------------------------------------------------------------------

local function path_key(abs)
    return vim.fs.normalize(abs):lower() -- Windows paths are case-insensitive
end

local function file_item(tag, abs, rel)
    local icon, icon_hl = "", nil
    local ok, devicons = pcall(require, "nvim-web-devicons")
    if ok then
        icon, icon_hl = devicons.get_icon(rel, vim.fn.fnamemodify(rel, ":e"), { default = true })
    end
    local dir = vim.fn.fnamemodify(rel, ":h")
    return {
        tag = tag,
        icon = icon,
        icon_hl = icon_hl,
        name = vim.fn.fnamemodify(rel, ":t"),
        detail = dir ~= "." and dir or "",
        ordinal = rel,
        path = abs,
    }
end

local function collect_files(cwd, origin_buf)
    local items, seen = {}, {}
    local function add(tag, abs)
        local key = path_key(abs)
        if seen[key] then return end
        seen[key] = true
        items[#items + 1] = file_item(tag, abs, vim.fn.fnamemodify(abs, ":~:."))
    end

    -- Open buffers, most recently used first.
    local bufs = vim.tbl_filter(function(b)
        return vim.bo[b].buflisted and vim.bo[b].buftype == "" and vim.api.nvim_buf_get_name(b) ~= ""
    end, vim.api.nvim_list_bufs())
    table.sort(bufs, function(a, b)
        return (vim.fn.getbufinfo(a)[1].lastused or 0) > (vim.fn.getbufinfo(b)[1].lastused or 0)
    end)
    for _, b in ipairs(bufs) do
        if b ~= origin_buf then add("Buffer", vim.api.nvim_buf_get_name(b)) end
    end

    -- Recent files under the current directory.
    local cwd_key = path_key(cwd) .. "/"
    for _, f in ipairs(vim.v.oldfiles) do
        local abs = vim.fn.fnamemodify(f, ":p")
        if vim.startswith(path_key(abs), cwd_key) and vim.uv.fs_stat(abs) then add("Recent", abs) end
    end

    -- Every project file (respects .gitignore).
    local ok, res = pcall(function()
        return vim.system(
            { "fd", "--type", "f", "--hidden", "--exclude", ".git", "--color", "never" },
            { cwd = cwd, text = true }
        ):wait(3000)
    end)
    if ok and res.stdout then
        local count = 0
        for rel in res.stdout:gmatch("[^\r\n]+") do
            count = count + 1
            if count > MAX_FILES then break end
            local abs = cwd .. "/" .. rel
            local key = path_key(abs)
            if not seen[key] then
                seen[key] = true
                local item = file_item("File", abs, rel:gsub("\\", "/"))
                items[#items + 1] = item
            end
        end
    end
    return items
end

local function collect_buffer_symbols(bufnr)
    local items = {}
    local clients = vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/documentSymbol" })
    if #clients == 0 then return items end
    local params = { textDocument = vim.lsp.util.make_text_document_params(bufnr) }
    local results = vim.lsp.buf_request_sync(bufnr, "textDocument/documentSymbol", params, 600) or {}
    for client_id, res in pairs(results) do
        local client = vim.lsp.get_client_by_id(client_id)
        if res.result and client then
            for _, loc in ipairs(vim.lsp.util.symbols_to_items(res.result, bufnr, client.offset_encoding)) do
                items[#items + 1] = {
                    tag = loc.kind or "Symbol",
                    icon = "󰘦",
                    icon_hl = "SearchEverywhereKind",
                    name = (loc.text or ""):gsub("^%[.-%]%s*", ""),
                    detail = vim.fn.fnamemodify(loc.filename, ":t") .. ":" .. loc.lnum,
                    path = loc.filename,
                    lnum = loc.lnum,
                    col = loc.col,
                }
                items[#items].ordinal = items[#items].name
            end
        end
    end
    return items
end

local function collect_actions(bufnr)
    -- Curated, human-named actions (lua/config/actions.lua) come first; raw commands and
    -- described keymaps follow, minus keymaps a curated action already covers.
    local curated, covered = require("config.actions").items(require("config.actions").context())
    local items = {}

    local function add_commands(cmds)
        for name, cmd in pairs(cmds) do
            local desc = cmd.definition or ""
            if desc:find("\n") then desc = "" end
            items[#items + 1] = {
                tag = "Command",
                icon = "",
                icon_hl = "SearchEverywhereKind",
                name = name,
                detail = desc,
                ordinal = name .. " " .. desc,
                run = function()
                    if cmd.nargs == "1" or cmd.nargs == "+" then
                        -- needs arguments: put it on the command line for the user to finish
                        vim.api.nvim_feedkeys(":" .. name .. " ", "n", false)
                    else
                        vim.cmd(name)
                    end
                end,
            }
        end
    end
    add_commands(vim.api.nvim_get_commands({}))
    add_commands(vim.api.nvim_buf_get_commands(bufnr, {}))

    local seen = {}
    local function add_maps(maps)
        for _, m in ipairs(maps) do
            local lhs = m.lhs
            local shown = lhs:gsub("^<Space>", "<leader>"):gsub("^ ", "<leader>")
            if m.desc and m.desc ~= "" and not seen[lhs] and not covered[shown] and not lhs:find("^<Plug>") then
                seen[lhs] = true
                items[#items + 1] = {
                    tag = "Keymap",
                    icon = "󰌌",
                    icon_hl = "SearchEverywhereKind",
                    name = m.desc,
                    detail = shown,
                    ordinal = m.desc .. " " .. shown,
                    run = function() vim.api.nvim_feedkeys(vim.keycode(lhs), "mt", false) end,
                }
            end
        end
    end
    add_maps(vim.api.nvim_buf_get_keymap(bufnr, "n")) -- buffer-local first: they win
    add_maps(vim.api.nvim_get_keymap("n"))

    table.sort(items, function(a, b) return a.name:lower() < b.name:lower() end)
    return vim.list_extend(curated, items)
end

-- Picker ---------------------------------------------------------------------------------------

local function make_display(entry)
    local item = entry.value
    local icon = item.icon or " "
    local tag = string.format("%-9s", item.tag)
    local str = icon .. " " .. tag .. " " .. item.name
    local hls = {}
    if item.icon_hl then hls[#hls + 1] = { { 0, #icon }, item.icon_hl } end
    local tag_start = #icon + 1
    hls[#hls + 1] = { { tag_start, tag_start + #tag }, "SearchEverywhereKind" }
    if item.detail and item.detail ~= "" then
        local detail_start = #str + 2
        str = str .. "  " .. item.detail
        hls[#hls + 1] = { { detail_start, #str }, "SearchEverywhereDim" }
    end
    return str, hls
end

local function make_previewer()
    local previewers = require("telescope.previewers")
    local conf = require("telescope.config").values
    return previewers.new_buffer_previewer({
        title = "Preview",
        define_preview = function(self, entry)
            local item = entry.value
            if item.path then
                conf.buffer_previewer_maker(item.path, self.state.bufnr, {
                    bufname = self.state.bufname,
                    winid = self.state.winid,
                    callback = function(bufnr)
                        if not item.lnum then return end
                        pcall(vim.api.nvim_buf_set_extmark, bufnr, ns, item.lnum - 1, 0,
                            { line_hl_group = "TelescopePreviewLine" })
                        pcall(vim.api.nvim_win_set_cursor, self.state.winid, { item.lnum, 0 })
                        vim.api.nvim_win_call(self.state.winid, function() vim.cmd("normal! zz") end)
                    end,
                })
            else
                local lines = { item.tag .. ": " .. item.name }
                if item.detail and item.detail ~= "" then
                    vim.list_extend(lines, { "", item.detail })
                end
                vim.api.nvim_buf_set_lines(self.state.bufnr, 0, -1, false, lines)
            end
        end,
    })
end

-- Curated actions (item.boost) rank ahead of files/commands with a similar match, so typing
-- "terminal" puts the Terminal action above terminal.lua. Telescope scores: lower is better,
-- negative means filtered out. An empty prompt keeps list order (files first, like the IDE).
local function boosted_sorter(sorter)
    local score = sorter.scoring_function
    sorter.scoring_function = function(self, prompt, line, entry, ...)
        local s = score(self, prompt, line, entry, ...)
        local item = entry and entry.value
        if prompt ~= "" and s and s > 0 and type(item) == "table" and item.name then
            if item.boost then s = s * 0.25 * (1 + #item.name * 0.01) end -- shorter wins ties
            -- names that equal / start with the query beat ones that merely contain it
            local name, q = item.name:lower(), vim.trim(prompt):lower()
            if name == q then
                s = s * 0.1
            elseif vim.startswith(name, q) then
                s = s * 0.5
            end
        end
        return s
    end
    return sorter
end

local function list_picker(opts, items)
    local pickers = require("telescope.pickers")
    local finders = require("telescope.finders")
    local conf = require("telescope.config").values
    local actions = require("telescope.actions")
    local action_state = require("telescope.actions.state")
    local tabs_attach = opts.attach_mappings

    pickers.new(opts, {
        finder = finders.new_table({
            results = items,
            entry_maker = function(item)
                return {
                    value = item,
                    ordinal = item.ordinal,
                    display = make_display,
                    -- fields telescope's own file actions (<C-v>, <C-x>, <C-t>, send to qflist) use
                    path = item.path,
                    filename = item.path,
                    lnum = item.lnum,
                    col = item.col,
                }
            end,
        }),
        sorter = boosted_sorter(conf.generic_sorter(opts)),
        previewer = make_previewer(),
        attach_mappings = function(prompt_bufnr, map)
            -- Files and symbols use telescope's default open; commands and keymaps run.
            actions.select_default:replace_if(function()
                local e = action_state.get_selected_entry()
                return e ~= nil and e.value.run ~= nil
            end, function()
                local e = action_state.get_selected_entry()
                actions.close(prompt_bufnr)
                vim.schedule(e.value.run)
            end)
            return tabs_attach(prompt_bufnr, map)
        end,
    }):find()
end

function M.open(tab, query)
    tab = tab or "All"
    local builtin = require("telescope.builtin")
    local opts = {
        prompt_title = tab_title(tab),
        default_text = query,
        attach_mappings = tab_mappings(tab),
    }
    local bufnr = vim.api.nvim_get_current_buf()

    if tab == "All" then
        local items = collect_files(vim.fs.normalize(vim.uv.cwd()), bufnr)
        vim.list_extend(items, collect_buffer_symbols(bufnr))
        vim.list_extend(items, collect_actions(bufnr))
        list_picker(opts, items)
    elseif tab == "Files" then
        builtin.find_files(opts)
    elseif tab == "Symbols" then
        if #vim.lsp.get_clients({ bufnr = bufnr, method = "workspace/symbol" }) > 0 then
            builtin.lsp_dynamic_workspace_symbols(opts)
        else
            builtin.treesitter(opts)
        end
    elseif tab == "Text" then
        builtin.live_grep(opts)
    elseif tab == "Actions" then
        list_picker(opts, collect_actions(bufnr))
    else
        vim.notify("Search Everywhere: unknown tab " .. tab, vim.log.levels.ERROR)
    end
end

return M
