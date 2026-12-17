-- Curated, human-named actions for Search Everywhere (JetBrains "Find Action").
-- Type e.g. "terminal", "code actions", "colorscheme", "rename", "format" in <leader><leader>.
--
-- Each action:
--   name      what the user searches for and sees
--   cat       category shown on the right (File, Edit, Code, View, ...)
--   keys      optional existing shortcut(s), shown as a hint; keymaps with these lhs are not
--             listed a second time in the raw keymap section
--   alias     extra search words (synonyms) that also match but aren't displayed
--   when      optional fn(ctx) -> bool; the action is only offered when it returns true
--   run       fn(ctx), called after the picker closes, in the window it was opened from
--
-- ctx = { buf, win, ft, file, cwd }
local M = {}

local api = vim.api

-- Helpers --------------------------------------------------------------------------------------

local function notify(msg, level) vim.notify(msg, level or vim.log.levels.INFO, { title = "Actions" }) end

local function cmd(c) return function() vim.cmd(c) end end

local function tb(name, opts)
    return function() require("telescope.builtin")[name](opts or {}) end
end

local function feed(keys, remap)
    api.nvim_feedkeys(vim.keycode(keys), remap and "m" or "n", false)
end

local function has_lsp(method)
    return function(ctx) return #vim.lsp.get_clients({ bufnr = ctx.buf, method = method }) > 0 end
end

local function any_lsp(ctx) return #vim.lsp.get_clients({ bufnr = ctx.buf }) > 0 end
local function is_ft(...)
    local fts = { ... }
    return function(ctx) return vim.tbl_contains(fts, ctx.ft) end
end
local function has_file(ctx) return ctx.file ~= "" and vim.bo[ctx.buf].buftype == "" end
local function in_git(ctx) return vim.fs.root(ctx.cwd, ".git") ~= nil end
local function cargo_project(ctx) return vim.fs.root(ctx.cwd, "Cargo.toml") ~= nil end
local function is_cargo_toml(ctx) return vim.fs.basename(ctx.file) == "Cargo.toml" end
local function exe(name) return function() return vim.fn.executable(name) == 1 end end

local function toggle_local(opt, label)
    return function()
        local v = not vim.opt_local[opt]:get()
        vim.opt_local[opt] = v
        notify((label or opt) .. (v and " on" or " off"))
    end
end

local function rust(...)
    local args = { ... }
    return function() vim.cmd.RustLsp(#args == 1 and args[1] or args) end
end

local function crates(fn) return function() require("crates")[fn]() end end

-- Runs a shell command in toggleterm terminal 1 (opening it if needed).
local function in_terminal(command)
    return function() require("toggleterm").exec(command, 1) end
end

local function listed_bufs()
    return vim.tbl_filter(function(b) return vim.bo[b].buflisted end, api.nvim_list_bufs())
end

local function copy(text, what)
    vim.fn.setreg("+", text)
    vim.fn.setreg('"', text)
    notify("Copied " .. what .. ": " .. text)
end

-- Bigger actions -------------------------------------------------------------------------------

local function close_buffer(ctx)
    local b = ctx.buf
    if #listed_bufs() > 1 then vim.cmd("bprevious") else vim.cmd("enew") end
    local ok = pcall(vim.cmd, "confirm bdelete " .. b)
    if not ok and api.nvim_buf_is_valid(b) then api.nvim_set_current_buf(b) end
end

local function close_other_buffers(ctx)
    local skipped = 0
    for _, b in ipairs(listed_bufs()) do
        if b ~= ctx.buf then
            if vim.bo[b].modified then
                skipped = skipped + 1
            else
                pcall(api.nvim_buf_delete, b, {})
            end
        end
    end
    if skipped > 0 then notify(skipped .. " modified buffer(s) kept open", vim.log.levels.WARN) end
end

local function new_file(ctx)
    local dir = has_file(ctx) and vim.fn.fnamemodify(ctx.file, ":p:h") or ctx.cwd
    vim.ui.input({ prompt = "New file: ", default = vim.fn.fnamemodify(dir, ":~:.") .. "/", completion = "file" },
        function(path)
            if not path or path == "" or path:match("[/\\]$") then return end
            vim.fn.mkdir(vim.fn.fnamemodify(path, ":p:h"), "p")
            vim.cmd.edit(vim.fn.fnameescape(path))
        end)
end

local function save_as()
    vim.ui.input({ prompt = "Save as: ", default = vim.fn.expand("%:~:."), completion = "file" }, function(path)
        if not path or path == "" then return end
        vim.fn.mkdir(vim.fn.fnamemodify(path, ":p:h"), "p")
        vim.cmd("saveas " .. vim.fn.fnameescape(path))
    end)
end

local function rename_file(ctx)
    local old = ctx.file
    vim.ui.input({ prompt = "Rename to: ", default = vim.fn.fnamemodify(old, ":~:."), completion = "file" },
        function(new)
            if not new or new == "" then return end
            new = vim.fn.fnamemodify(new, ":p")
            if vim.fs.normalize(new) == vim.fs.normalize(old) then return end
            if vim.uv.fs_stat(new) then return notify("Already exists: " .. new, vim.log.levels.ERROR) end
            if vim.bo[ctx.buf].modified then vim.cmd.write() end
            vim.fn.mkdir(vim.fn.fnamemodify(new, ":h"), "p")
            if vim.fn.rename(old, new) ~= 0 then return notify("Rename failed", vim.log.levels.ERROR) end
            vim.cmd.edit(vim.fn.fnameescape(new))
            pcall(api.nvim_buf_delete, ctx.buf, { force = true })
            notify("Renamed to " .. vim.fn.fnamemodify(new, ":~:."))
        end)
end

local function delete_file(ctx)
    local name = vim.fn.fnamemodify(ctx.file, ":~:.")
    vim.ui.select({ "Delete", "Cancel" }, { prompt = "Delete " .. name .. "?" }, function(choice)
        if choice ~= "Delete" then return end
        if vim.fn.delete(ctx.file) ~= 0 then return notify("Delete failed", vim.log.levels.ERROR) end
        if #listed_bufs() > 1 then vim.cmd("bprevious") else vim.cmd("enew") end
        pcall(api.nvim_buf_delete, ctx.buf, { force = true })
        notify("Deleted " .. name)
    end)
end

local function reveal_in_os(ctx)
    local path = has_file(ctx) and ctx.file or ctx.cwd
    if vim.fn.has("win32") == 1 then
        vim.system({ "explorer.exe", "/select," .. vim.fs.normalize(path):gsub("/", "\\") })
    else
        vim.ui.open(vim.fn.fnamemodify(path, ":h"))
    end
end

local function trim_whitespace()
    local view = vim.fn.winsaveview()
    vim.cmd([[keeppatterns silent! %s/\s\+$//e]])
    vim.fn.winrestview(view)
    notify("Trailing whitespace removed")
end

local function set_indent()
    vim.ui.select({ "2 spaces", "4 spaces", "8 spaces", "Tabs" }, { prompt = "Indentation" }, function(choice)
        if not choice then return end
        if choice == "Tabs" then
            vim.bo.expandtab = false
        else
            local n = tonumber(choice:match("%d+"))
            vim.bo.expandtab = true
            vim.bo.shiftwidth, vim.bo.tabstop, vim.bo.softtabstop = n, n, n
        end
        notify("Indentation: " .. choice)
    end)
end

local function line_endings()
    vim.ui.select({ "unix (LF)", "dos (CRLF)", "mac (CR)" }, { prompt = "Line endings (current: " .. vim.bo.fileformat .. ")" },
        function(choice)
            if not choice then return end
            vim.bo.fileformat = choice:match("^%a+")
            notify("Line endings: " .. choice .. " (save to apply)")
        end)
end

local function go_to_line()
    vim.ui.input({ prompt = "Go to line[:col]: " }, function(s)
        local l, c = (s or ""):match("^%s*(%d+)%s*:?%s*(%d*)")
        if not l then return end
        vim.cmd("normal! m'")
        local last = api.nvim_buf_line_count(0)
        api.nvim_win_set_cursor(0, { math.min(tonumber(l) or 1, last), math.max((tonumber(c) or 1) - 1, 0) })
        vim.cmd("normal! zz")
    end)
end

local function replace_in_file()
    local word = vim.fn.escape(vim.fn.expand("<cword>"), [[/\]])
    feed(":%s/\\V" .. word .. "//gc<Left><Left><Left>")
end

local function replace_in_files(ctx)
    if vim.fn.executable("rg") == 0 then return notify("ripgrep (rg) not found", vim.log.levels.ERROR) end
    vim.ui.input({ prompt = "Replace in files - find (literal): ", default = vim.fn.expand("<cword>") }, function(find)
        if not find or find == "" then return end
        vim.ui.input({ prompt = "Replace '" .. find .. "' with: " }, function(rep)
            if rep == nil then return end
            local res = vim.system({ "rg", "--vimgrep", "--fixed-strings", "--hidden", "--glob", "!.git", "--", find },
                { cwd = ctx.cwd, text = true }):wait()
            local lines = vim.split(res.stdout or "", "\r?\n", { trimempty = true })
            if #lines == 0 then return notify("No matches for '" .. find .. "'") end
            local files = {}
            for _, l in ipairs(lines) do files[l:match("^(.-):%d+:%d+:")] = true end
            local nfiles = vim.tbl_count(files)
            vim.ui.select({ "Replace", "Cancel" },
                { prompt = ("Replace %d match(es) in %d file(s)?"):format(#lines, nfiles) }, function(choice)
                    if choice ~= "Replace" then return end
                    vim.fn.setqflist({}, " ", { title = "Replace " .. find, lines = lines, efm = "%f:%l:%c:%m" })
                    local pat = "\\V" .. vim.fn.escape(find, [[/\]])
                    local sub = vim.fn.escape(rep, [[/\&~]])
                    vim.cmd("silent cfdo keeppatterns %s/" .. pat .. "/" .. sub .. "/ge | update")
                    notify(("Replaced in %d file(s); matches are in the quickfix list"):format(nfiles))
                end)
        end)
    end)
end

local function run_in_terminal()
    vim.ui.input({ prompt = "Run in terminal: ", completion = "shellcmd" }, function(c)
        if c and c ~= "" then require("toggleterm").exec(c, 1) end
    end)
end

local function new_terminal()
    local used = {}
    for _, t in ipairs(require("toggleterm.terminal").get_all(true)) do used[t.id] = true end
    local id = 1
    while used[id] do id = id + 1 end
    vim.cmd(id .. "ToggleTerm")
end

local function lazygit()
    require("toggleterm.terminal").Terminal
        :new({ cmd = "lazygit", direction = "float", hidden = true, close_on_exit = true })
        :toggle()
end

local function git_blame_line(ctx)
    local lnum = api.nvim_win_get_cursor(0)[1]
    local res = vim.system({ "git", "blame", "-L", lnum .. "," .. lnum, "--date=short", "--", ctx.file },
        { cwd = vim.fn.fnamemodify(ctx.file, ":h"), text = true }):wait()
    if res.code ~= 0 then return notify(vim.trim(res.stderr or "git blame failed"), vim.log.levels.WARN) end
    local line = vim.trim(res.stdout):gsub("%s+%d+%)%s.*$", ")")
    notify(line)
end

local colorcolumn_saved = nil
local function toggle_colorcolumn()
    if vim.wo.colorcolumn ~= "" then
        colorcolumn_saved = vim.wo.colorcolumn
        vim.wo.colorcolumn = ""
    else
        vim.wo.colorcolumn = colorcolumn_saved or "120"
    end
end

local function toggle_maximize()
    if vim.t.maximized then
        vim.cmd(vim.t.maximized)
        vim.t.maximized = nil
    else
        vim.t.maximized = vim.fn.winrestcmd()
        vim.cmd("wincmd _ | wincmd |")
    end
end

local function format_buffer(ctx)
    if #vim.lsp.get_clients({ bufnr = ctx.buf, method = "textDocument/formatting" }) > 0 then
        vim.lsp.buf.format({ bufnr = ctx.buf, async = true })
    else
        local view = vim.fn.winsaveview()
        vim.cmd("normal! gg=G")
        vim.fn.winrestview(view)
        notify("No LSP formatter: re-indented instead")
    end
end

local function code_action(ctx)
    if ctx.ft == "rust" and vim.fn.exists(":RustLsp") == 2 then
        vim.cmd.RustLsp("codeAction")
    else
        vim.lsp.buf.code_action()
    end
end

local function project_root(ctx)
    local root = vim.fs.root(has_file(ctx) and ctx.file or ctx.cwd, { ".git", "Cargo.toml", "package.json", "pyproject.toml", "go.mod" })
    if not root then return notify("No project root found", vim.log.levels.WARN) end
    vim.cmd.cd(vim.fn.fnameescape(root))
    notify("cwd: " .. root)
end

local function diag_jump(count, severity)
    return function() vim.diagnostic.jump({ count = count, severity = severity, float = true }) end
end

local config_dir = vim.fn.stdpath("config")

-- The list -------------------------------------------------------------------------------------

M.list = {
    -- File ---------------------------------------------------------------------------------------
    { cat = "File", name = "New File", alias = "create touch", run = new_file },
    { cat = "File", name = "New Scratch Buffer", alias = "empty untitled", run = cmd("enew") },
    { cat = "File", name = "Save", alias = "write", run = cmd("write"), when = has_file },
    { cat = "File", name = "Save All", alias = "write all wa", run = cmd("wall") },
    { cat = "File", name = "Save As...", alias = "write copy", run = save_as },
    { cat = "File", name = "Reload File from Disk", alias = "revert refresh edit!", run = cmd("edit!"), when = has_file },
    { cat = "File", name = "Rename File...", alias = "move mv", run = rename_file, when = has_file },
    { cat = "File", name = "Delete File", alias = "remove rm trash", run = delete_file, when = has_file },
    { cat = "File", name = "Close Buffer", alias = "close tab editor bd", run = close_buffer },
    { cat = "File", name = "Close Other Buffers", alias = "close all others", run = close_other_buffers },
    { cat = "File", name = "Copy Absolute Path", alias = "yank full path", when = has_file,
        run = function(ctx) copy(vim.fs.normalize(ctx.file), "path") end },
    { cat = "File", name = "Copy Relative Path", alias = "yank path", when = has_file,
        run = function(ctx) copy(vim.fn.fnamemodify(ctx.file, ":."):gsub("\\", "/"), "path") end },
    { cat = "File", name = "Copy File Name", alias = "yank name", when = has_file,
        run = function(ctx) copy(vim.fn.fnamemodify(ctx.file, ":t"), "name") end },
    { cat = "File", name = "Copy Path:Line Reference", alias = "yank location", when = has_file,
        run = function(ctx) copy(vim.fn.fnamemodify(ctx.file, ":."):gsub("\\", "/") .. ":" .. api.nvim_win_get_cursor(0)[1], "reference") end },
    { cat = "File", name = "Reveal in File Explorer (OS)", alias = "show in explorer finder open folder", run = reveal_in_os },
    { cat = "File", name = "Open with Default App", alias = "system open external", when = has_file,
        run = function(ctx) vim.ui.open(ctx.file) end },
    { cat = "File", name = "Recent Files", alias = "history oldfiles", keys = "<leader>sr", run = tb("oldfiles", { only_cwd = true }) },
    { cat = "File", name = "Switch Buffer", alias = "open buffers editors", keys = "<leader>sb",
        run = tb("buffers", { sort_mru = true, ignore_current_buffer = true }) },
    { cat = "File", name = "Change File Type / Language", alias = "filetype syntax mode", run = tb("filetypes") },
    { cat = "File", name = "Change Line Endings (LF/CRLF)", alias = "fileformat newline crlf lf", run = line_endings },
    { cat = "File", name = "Change Directory to File's Folder", alias = "cd cwd", when = has_file,
        run = function(ctx) vim.cmd.cd(vim.fn.fnameescape(vim.fn.fnamemodify(ctx.file, ":h"))); notify("cwd: " .. vim.uv.cwd()) end },
    { cat = "File", name = "Change Directory to Project Root", alias = "cd cwd root", run = project_root },

    -- Edit ---------------------------------------------------------------------------------------
    { cat = "Edit", name = "Undo", alias = "u", run = cmd("undo") },
    { cat = "Edit", name = "Redo", run = cmd("redo") },
    { cat = "Edit", name = "Undo Tree / Local History", alias = "history", run = function()
        vim.cmd("packadd nvim.undotree")
        vim.cmd("Undotree")
    end, when = function() return #api.nvim_get_runtime_file("pack/*/opt/nvim.undotree", false) > 0 end },
    { cat = "Edit", name = "Select All", alias = "ggVG", run = function() feed("ggVG") end },
    { cat = "Edit", name = "Copy Whole File", alias = "yank all clipboard", run = function()
        vim.cmd("silent %y+"); notify("Copied " .. api.nvim_buf_line_count(0) .. " lines")
    end },
    { cat = "Edit", name = "Toggle Line Comment", alias = "comment uncomment gcc", keys = "gcc", run = function() feed("gcc", true) end },
    { cat = "Edit", name = "Duplicate Line", alias = "copy line down", run = function() feed("yyp") end },
    { cat = "Edit", name = "Replace in File", alias = "substitute find replace", run = replace_in_file },
    { cat = "Edit", name = "Replace in Files (Project)", alias = "find replace all substitute", run = replace_in_files },
    { cat = "Edit", name = "Trim Trailing Whitespace", alias = "strip spaces", run = trim_whitespace },
    { cat = "Edit", name = "Reindent File", alias = "auto indent", run = function()
        local view = vim.fn.winsaveview(); vim.cmd("normal! gg=G"); vim.fn.winrestview(view)
    end },
    { cat = "Edit", name = "Set Indentation...", alias = "tabs spaces shiftwidth tabstop", run = set_indent },
    { cat = "Edit", name = "Convert Indentation (retab)", alias = "tabs to spaces", run = cmd("retab!") },
    { cat = "Edit", name = "Spelling Suggestions", alias = "spell fix z=", run = tb("spell_suggest") },
    { cat = "Edit", name = "Clear Search Highlight", alias = "nohlsearch noh", run = cmd("nohlsearch") },
    { cat = "Edit", name = "Paste from Register", alias = "registers clipboard history", run = tb("registers") },

    -- Navigate / Search --------------------------------------------------------------------------
    { cat = "Search", name = "Find Files", alias = "open file goto", keys = "<leader>sf", run = tb("find_files") },
    { cat = "Search", name = "Find in Files", alias = "grep text search project", keys = "<leader>sg", run = tb("live_grep") },
    { cat = "Search", name = "Find Word Under Cursor", alias = "grep string", keys = "<leader>sw", run = tb("grep_string") },
    { cat = "Search", name = "Find in Current File", alias = "search buffer", keys = "<leader>s/", run = tb("current_buffer_fuzzy_find") },
    { cat = "Search", name = "Go to Line...", alias = "goto jump line number", run = go_to_line },
    { cat = "Search", name = "Resume Last Search", alias = "repeat", keys = "<leader>s.", run = tb("resume") },
    { cat = "Search", name = "Find Config File", alias = "neovim settings dotfiles", run = tb("find_files", { cwd = config_dir }) },
    { cat = "Search", name = "Help Tags", alias = "documentation manual", keys = "<leader>sh", run = tb("help_tags") },
    { cat = "Search", name = "Keymaps", alias = "shortcuts bindings keys", keys = "<leader>sk", run = tb("keymaps") },
    { cat = "Search", name = "Commands", alias = "ex", run = tb("commands") },
    { cat = "Search", name = "Command History", alias = "recent commands", run = tb("command_history") },
    { cat = "Search", name = "Search History", run = tb("search_history") },
    { cat = "Search", name = "Marks / Bookmarks", alias = "bookmark", run = tb("marks") },
    { cat = "Search", name = "Jump List (Recent Locations)", alias = "back forward navigation", run = tb("jumplist") },
    { cat = "Search", name = "Quickfix List", alias = "qf results", run = tb("quickfix") },
    { cat = "Search", name = "Location List", alias = "loclist", run = tb("loclist") },
    { cat = "Search", name = "Treesitter Symbols", alias = "outline structure", run = tb("treesitter") },
    { cat = "Search", name = "Highlight Groups", alias = "colors hl", run = tb("highlights") },
    { cat = "Search", name = "Vim Options", alias = "settings set", run = tb("vim_options") },
    { cat = "Search", name = "Autocommands", alias = "events", run = tb("autocommands") },

    -- Code (LSP) ---------------------------------------------------------------------------------
    { cat = "Code", name = "Code Actions", alias = "quick fix intention alt enter lightbulb", keys = "gra",
        run = code_action, when = has_lsp("textDocument/codeAction") },
    { cat = "Code", name = "Rename Symbol", alias = "refactor", keys = "grn", run = function() vim.lsp.buf.rename() end,
        when = has_lsp("textDocument/rename") },
    { cat = "Code", name = "Format Document", alias = "reformat prettier rustfmt", run = format_buffer },
    { cat = "Code", name = "Organize Imports", alias = "optimize imports", when = has_lsp("textDocument/codeAction"),
        run = function() vim.lsp.buf.code_action({ context = { only = { "source.organizeImports" }, diagnostics = {} }, apply = true }) end },
    { cat = "Code", name = "Go to Definition", alias = "declaration jump", keys = "gd", run = function() vim.lsp.buf.definition() end,
        when = has_lsp("textDocument/definition") },
    { cat = "Code", name = "Go to Declaration", keys = "gD", run = function() vim.lsp.buf.declaration() end,
        when = has_lsp("textDocument/declaration") },
    { cat = "Code", name = "Go to Type Definition", keys = "grt", run = tb("lsp_type_definitions"),
        when = has_lsp("textDocument/typeDefinition") },
    { cat = "Code", name = "Go to Implementation", alias = "implementations", keys = "gri", run = tb("lsp_implementations"),
        when = has_lsp("textDocument/implementation") },
    { cat = "Code", name = "Find Usages / References", alias = "references callers", keys = "grr", run = tb("lsp_references"),
        when = has_lsp("textDocument/references") },
    { cat = "Code", name = "Call Hierarchy: Incoming Calls", alias = "callers", run = tb("lsp_incoming_calls"),
        when = has_lsp("callHierarchy/incomingCalls") },
    { cat = "Code", name = "Call Hierarchy: Outgoing Calls", alias = "callees", run = tb("lsp_outgoing_calls"),
        when = has_lsp("callHierarchy/outgoingCalls") },
    { cat = "Code", name = "File Structure / Document Symbols", alias = "outline symbols", keys = "gO",
        run = tb("lsp_document_symbols"), when = has_lsp("textDocument/documentSymbol") },
    { cat = "Code", name = "Workspace Symbols", alias = "symbol class function", keys = "<leader>ss",
        run = tb("lsp_dynamic_workspace_symbols"), when = has_lsp("workspace/symbol") },
    { cat = "Code", name = "Quick Documentation (Hover)", alias = "docs hover info", keys = "K", run = function() vim.lsp.buf.hover() end,
        when = has_lsp("textDocument/hover") },
    { cat = "Code", name = "Parameter Info (Signature Help)", alias = "signature arguments", run = function() vim.lsp.buf.signature_help() end,
        when = has_lsp("textDocument/signatureHelp") },
    { cat = "Code", name = "Toggle Inlay Hints", alias = "type hints", keys = "<leader>th", when = has_lsp("textDocument/inlayHint"),
        run = function()
            local on = not vim.lsp.inlay_hint.is_enabled()
            vim.lsp.inlay_hint.enable(on)
            notify("Inlay hints " .. (on and "on" or "off"))
        end },
    { cat = "Code", name = "Restart Language Server", alias = "lsp reload", run = cmd("LspRestart"), when = any_lsp },
    { cat = "Code", name = "Stop Language Server", alias = "lsp", run = cmd("LspStop"), when = any_lsp },
    { cat = "Code", name = "Language Server Info", alias = "lsp health status", run = cmd("LspInfo") },
    { cat = "Code", name = "Language Server Log", alias = "lsp", run = cmd("LspLog") },

    -- Diagnostics --------------------------------------------------------------------------------
    { cat = "Problems", name = "Show Line Diagnostics", alias = "error message problem", keys = "<leader>d",
        run = function() vim.diagnostic.open_float() end },
    { cat = "Problems", name = "Problems (This File)", alias = "diagnostics errors warnings", run = tb("diagnostics", { bufnr = 0 }) },
    { cat = "Problems", name = "Problems (Project)", alias = "diagnostics errors warnings workspace", keys = "<leader>sd", run = tb("diagnostics") },
    { cat = "Problems", name = "Next Problem", alias = "diagnostic", keys = "]d", run = diag_jump(1) },
    { cat = "Problems", name = "Previous Problem", alias = "diagnostic", keys = "[d", run = diag_jump(-1) },
    { cat = "Problems", name = "Next Error", alias = "diagnostic", run = diag_jump(1, vim.diagnostic.severity.ERROR) },
    { cat = "Problems", name = "Previous Error", alias = "diagnostic", run = diag_jump(-1, vim.diagnostic.severity.ERROR) },
    { cat = "Problems", name = "Problems to Quickfix List", alias = "diagnostics qf", run = function() vim.diagnostic.setqflist() end },
    { cat = "Problems", name = "Toggle Diagnostics", alias = "errors hide show", run = function()
        local on = not vim.diagnostic.is_enabled()
        vim.diagnostic.enable(on)
        notify("Diagnostics " .. (on and "on" or "off"))
    end },
    { cat = "Problems", name = "Toggle Diagnostic Lines (inline vs. below)", alias = "virtual lines text", run = function()
        local lines = not vim.diagnostic.config().virtual_lines
        -- Both styles only show on the cursor line (see config/lsp.lua).
        vim.diagnostic.config({
            virtual_lines = lines and { current_line = true } or false,
            virtual_text = not lines and { current_line = true, spacing = 2, source = "if_many", prefix = "●" } or false,
        })
    end },

    -- Rust ---------------------------------------------------------------------------------------
    { cat = "Rust", name = "Rust: Runnables", alias = "run main binary", keys = "<leader>rr", run = rust("runnables"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Run Last Runnable", alias = "rerun", run = rust("runnables", "last"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Testables", alias = "test", keys = "<leader>rt", run = rust("testables"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Run Test Under Cursor", alias = "test", run = rust("run"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Related Tests", alias = "test", run = rust("relatedTests"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Expand Macro", keys = "<leader>rm", run = rust("expandMacro"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Explain Error", alias = "rustc --explain", keys = "<leader>re", run = rust("explainError", "current"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Render Diagnostic", keys = "<leader>rd", run = rust("renderDiagnostic", "current"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Related Diagnostics", run = rust("relatedDiagnostics"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Open Cargo.toml", keys = "<leader>rc", run = rust("openCargo"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Parent Module", keys = "<leader>rp", run = rust("parentModule"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Open docs.rs", alias = "documentation external", run = rust("openDocs"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Join Lines", run = rust("joinLines"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Move Item Up", run = rust("moveItem", "up"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Move Item Down", run = rust("moveItem", "down"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Structural Search & Replace", alias = "ssr", run = rust("ssr"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Rebuild Proc Macros", run = rust("rebuildProcMacros"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Reload Workspace", alias = "cargo refresh", run = rust("reloadWorkspace"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: Run Clippy / Check Now", alias = "flycheck", run = rust("flyCheck"), when = is_ft("rust") },
    { cat = "Rust", name = "Rust: View Syntax Tree", run = rust("syntaxTree"), when = is_ft("rust") },
    { cat = "Cargo", name = "Cargo: Run", run = in_terminal("cargo run"), when = cargo_project },
    { cat = "Cargo", name = "Cargo: Build", run = in_terminal("cargo build"), when = cargo_project },
    { cat = "Cargo", name = "Cargo: Build Release", run = in_terminal("cargo build --release"), when = cargo_project },
    { cat = "Cargo", name = "Cargo: Test", run = in_terminal("cargo test"), when = cargo_project },
    { cat = "Cargo", name = "Cargo: Check", run = in_terminal("cargo check"), when = cargo_project },
    { cat = "Cargo", name = "Cargo: Clippy", alias = "lint", run = in_terminal("cargo clippy"), when = cargo_project },
    { cat = "Cargo", name = "Cargo: Format Project", alias = "fmt rustfmt", run = in_terminal("cargo fmt"), when = cargo_project },
    { cat = "Cargo", name = "Cargo: Update Lockfile", run = in_terminal("cargo update"), when = cargo_project },
    { cat = "Cargo", name = "Cargo: Open Docs", alias = "doc", run = in_terminal("cargo doc --open"), when = cargo_project },
    { cat = "Crates", name = "Crates: Update All", alias = "dependencies", run = crates("update_all_crates"), when = is_cargo_toml },
    { cat = "Crates", name = "Crates: Upgrade All (Breaking)", alias = "dependencies", run = crates("upgrade_all_crates"), when = is_cargo_toml },
    { cat = "Crates", name = "Crates: Update Crate Under Cursor", run = crates("update_crate"), when = is_cargo_toml },
    { cat = "Crates", name = "Crates: Upgrade Crate Under Cursor", run = crates("upgrade_crate"), when = is_cargo_toml },
    { cat = "Crates", name = "Crates: Show Versions", run = crates("show_versions_popup"), when = is_cargo_toml },
    { cat = "Crates", name = "Crates: Show Features", run = crates("show_features_popup"), when = is_cargo_toml },
    { cat = "Crates", name = "Crates: Show Dependencies", run = crates("show_dependencies_popup"), when = is_cargo_toml },
    { cat = "Crates", name = "Crates: Open Documentation", run = crates("open_documentation"), when = is_cargo_toml },
    { cat = "Crates", name = "Crates: Open crates.io", run = crates("open_crates_io"), when = is_cargo_toml },
    { cat = "Crates", name = "Crates: Open Repository", run = crates("open_repository"), when = is_cargo_toml },

    -- Run ----------------------------------------------------------------------------------------
    { cat = "Run", name = "Run Command in Terminal...", alias = "shell execute exec", run = run_in_terminal },
    { cat = "Run", name = "Run Current Lua File", alias = "source luafile execute", run = cmd("source %"), when = is_ft("lua", "vim") },
    { cat = "Run", name = "Run Current Python File", alias = "execute", when = is_ft("python"),
        run = function(ctx) require("toggleterm").exec("python " .. vim.fn.shellescape(ctx.file), 1) end },

    -- Terminal -----------------------------------------------------------------------------------
    { cat = "Terminal", name = "Terminal", alias = "toggle shell console powershell cmd", keys = { "<C-\\>", "<leader>tt" },
        run = cmd("ToggleTerm direction=horizontal") },
    { cat = "Terminal", name = "Terminal (Floating)", alias = "shell console popup", keys = "<leader>tf", run = cmd("ToggleTerm direction=float") },
    { cat = "Terminal", name = "Terminal (Side Panel)", alias = "shell console vertical right", run = cmd("ToggleTerm direction=vertical") },
    { cat = "Terminal", name = "Terminal (New Tab)", alias = "shell console tabpage", run = cmd("ToggleTerm direction=tab") },
    { cat = "Terminal", name = "New Terminal", alias = "shell console another second", run = new_terminal },
    { cat = "Terminal", name = "Select Terminal", alias = "switch shell", run = cmd("TermSelect") },
    { cat = "Terminal", name = "Toggle All Terminals", alias = "hide show", run = cmd("ToggleTermToggleAll") },
    { cat = "Terminal", name = "Claude Code", alias = "ai assistant agent chat anthropic split", keys = "<leader>cc",
        run = function() require("config.claude").toggle() end },
    { cat = "Terminal", name = "Send Current Line to Terminal", alias = "repl", run = cmd("ToggleTermSendCurrentLine") },

    -- View / Window ------------------------------------------------------------------------------
    { cat = "View", name = "File Explorer", alias = "project tree sidebar neotree", keys = "<leader>e", run = cmd("Neotree toggle left") },
    { cat = "View", name = "Reveal Current File in Explorer", alias = "select opened file locate tree", keys = "<leader>E", run = cmd("Neotree reveal left") },
    { cat = "View", name = "File Explorer (Floating)", alias = "tree", keys = "<leader>o", run = cmd("Neotree toggle float") },
    { cat = "View", name = "Open Buffers Panel", alias = "tree editors", run = cmd("Neotree toggle buffers right") },
    { cat = "View", name = "Change Colorscheme", alias = "theme colors appearance", run = tb("colorscheme", { enable_preview = true }) },
    { cat = "View", name = "Toggle Light / Dark Background", alias = "theme appearance", run = function()
        vim.o.background = vim.o.background == "dark" and "light" or "dark"
    end },
    { cat = "View", name = "Toggle Word Wrap", alias = "soft wrap lines", run = toggle_local("wrap", "Word wrap") },
    { cat = "View", name = "Toggle Line Numbers", alias = "gutter", run = toggle_local("number", "Line numbers") },
    { cat = "View", name = "Toggle Relative Line Numbers", alias = "gutter", run = toggle_local("relativenumber", "Relative numbers") },
    { cat = "View", name = "Toggle Show Whitespace", alias = "invisible characters list tabs", run = toggle_local("list", "Whitespace") },
    { cat = "View", name = "Toggle Spell Check", alias = "spelling", run = toggle_local("spell", "Spell check") },
    { cat = "View", name = "Toggle Indent Guides", alias = "indent lines blankline ibl", run = cmd("IBLToggle") },
    { cat = "View", name = "Toggle Cursor Line Highlight", run = toggle_local("cursorline", "Cursor line") },
    { cat = "View", name = "Toggle Right Margin (Color Column)", alias = "ruler guide", run = toggle_colorcolumn },
    { cat = "View", name = "Toggle Maximize Window", alias = "zoom fullscreen", run = toggle_maximize },
    { cat = "Window", name = "Split Right", alias = "vertical split vsplit", run = cmd("vsplit") },
    { cat = "Window", name = "Split Down", alias = "horizontal split", run = cmd("split") },
    { cat = "Window", name = "Close Window", alias = "split", run = cmd("close") },
    { cat = "Window", name = "Close Other Windows", alias = "only unsplit", run = cmd("only") },
    { cat = "Window", name = "Equalize Window Sizes", alias = "balance", run = cmd("wincmd =") },
    { cat = "Window", name = "New Tab Page", alias = "tabnew", run = cmd("tabnew") },
    { cat = "Window", name = "Close Tab Page", alias = "tabclose", run = cmd("tabclose"), when = function() return #api.nvim_list_tabpages() > 1 end },

    -- Git ----------------------------------------------------------------------------------------
    { cat = "Git", name = "Git: Status", alias = "changes modified", run = tb("git_status"), when = in_git },
    { cat = "Git", name = "Git: Status Tree", alias = "changes explorer", keys = "<leader>gs", run = cmd("Neotree toggle git_status float"), when = in_git },
    { cat = "Git", name = "Git: Log (Commits)", alias = "history", run = tb("git_commits"), when = in_git },
    { cat = "Git", name = "Git: File History", alias = "log commits buffer", run = tb("git_bcommits"), when = in_git },
    { cat = "Git", name = "Git: Branches / Checkout", alias = "switch branch", run = tb("git_branches"), when = in_git },
    { cat = "Git", name = "Git: Stash", run = tb("git_stash"), when = in_git },
    { cat = "Git", name = "Git: Blame Current Line", alias = "annotate who", run = git_blame_line,
        when = function(ctx) return has_file(ctx) and in_git(ctx) end },
    { cat = "Git", name = "Git: Blame File", alias = "annotate who", keys = "<leader>hB", run = cmd("Gitsigns blame"),
        when = function(ctx) return has_file(ctx) and in_git(ctx) end },
    { cat = "Git", name = "Git: Toggle Inline Blame", alias = "annotate who", keys = "<leader>tb",
        run = cmd("Gitsigns toggle_current_line_blame"), when = in_git },
    { cat = "Git", name = "Git: Preview Hunk", alias = "diff change", keys = "<leader>hp", run = cmd("Gitsigns preview_hunk"), when = in_git },
    { cat = "Git", name = "Git: Diff File", alias = "changes compare", keys = "<leader>hd", run = cmd("Gitsigns diffthis"),
        when = function(ctx) return has_file(ctx) and in_git(ctx) end },
    { cat = "Git", name = "Git: Find Tracked Files", run = tb("git_files"), when = in_git },
    { cat = "Git", name = "Lazygit", alias = "git ui", run = lazygit, when = exe("lazygit") },

    -- Tools / Config -----------------------------------------------------------------------------
    { cat = "Tools", name = "Lazy: Plugin Manager", alias = "plugins install", run = cmd("Lazy") },
    { cat = "Tools", name = "Lazy: Update Plugins", alias = "sync upgrade", run = cmd("Lazy sync") },
    { cat = "Tools", name = "Lazy: Startup Profile", alias = "plugins performance", run = cmd("Lazy profile") },
    { cat = "Tools", name = "Mason (Install Language Servers)", alias = "lsp formatter linter tools", run = cmd("Mason") },
    { cat = "Tools", name = "Update Treesitter Parsers", alias = "tsupdate syntax", run = cmd("TSUpdate") },
    { cat = "Tools", name = "Check Health", alias = "checkhealth diagnose", run = cmd("checkhealth") },
    { cat = "Tools", name = "Open Settings (init.lua)", alias = "config preferences", run = cmd("edit " .. vim.fn.fnameescape(config_dir .. "/init.lua")) },
    { cat = "Tools", name = "Open Options (options.lua)", alias = "config settings preferences", run = cmd("edit " .. vim.fn.fnameescape(config_dir .. "/lua/config/options.lua")) },
    { cat = "Tools", name = "Edit Actions List", alias = "config search everywhere", run = cmd("edit " .. vim.fn.fnameescape(config_dir .. "/lua/config/actions.lua")) },
    { cat = "Tools", name = "Messages / Notification Log", alias = "errors output", run = cmd("messages") },
    { cat = "Tools", name = "Inspect Highlight Under Cursor", alias = "syntax scope color", run = cmd("Inspect") },
    { cat = "Tools", name = "Inspect Syntax Tree", alias = "treesitter ast", run = cmd("InspectTree") },
    { cat = "Tools", name = "Restart Neovim", alias = "reload", run = cmd("restart"), when = function() return vim.fn.exists(":restart") == 2 end },
    { cat = "Tools", name = "Save All and Quit", alias = "exit close", run = cmd("wqall") },
    { cat = "Tools", name = "Quit", alias = "exit close", run = cmd("confirm qall") },
}

-- Picker items for the current context. Returns items plus a set of shortcut strings they cover.
function M.items(ctx)
    local items, covered = {}, {}
    for _, a in ipairs(M.list) do
        local ok, show = true, true
        if a.when then ok, show = pcall(a.when, ctx) end
        if ok and show then
            local keys = type(a.keys) == "table" and a.keys or { a.keys }
            for _, k in ipairs(keys) do covered[k] = true end
            local key_hint = #keys > 0 and table.concat(keys, " / ") or nil
            items[#items + 1] = {
                tag = "Action",
                icon = "",
                icon_hl = "SearchEverywhereKind",
                name = a.name,
                detail = key_hint and (a.cat .. "  " .. key_hint) or a.cat,
                ordinal = a.name .. " " .. a.cat .. (a.alias and (" " .. a.alias) or ""),
                boost = true,
                run = function()
                    local ok_run, err = pcall(a.run, ctx)
                    if not ok_run then notify(a.name .. ": " .. tostring(err), vim.log.levels.ERROR) end
                end,
            }
        end
    end
    return items, covered
end

function M.context()
    local buf = api.nvim_get_current_buf()
    return {
        buf = buf,
        win = api.nvim_get_current_win(),
        ft = vim.bo[buf].filetype,
        file = api.nvim_buf_get_name(buf),
        cwd = vim.fs.normalize(vim.uv.cwd()),
    }
end

return M
