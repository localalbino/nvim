-- blink.cmp source for .gitignore (and .dockerignore, which Neovim also gives the
-- gitignore filetype) files: completes file and directory names
-- relative to the directory the .gitignore lives in, so no leading ./ is needed.
-- Handles negation (!foo), anchored paths (/foo) and nested paths (foo/bar).
local Kind = require("blink.cmp.types").CompletionItemKind

local source = {}

function source.new()
    return setmetatable({}, { __index = source })
end

-- typing a / after a directory lists its contents
function source:get_trigger_characters()
    return { "/" }
end

function source:get_completions(ctx, callback)
    local items = {}
    local function done()
        callback({ items = items, is_incomplete_forward = false, is_incomplete_backward = false })
    end

    local before = ctx.line:sub(1, ctx.cursor[2])
    -- comments and glob patterns aren't literal paths we can complete
    if before:match("^%s*#") or before:find("[%*%?%[]") then
        return done()
    end

    local pattern = before:gsub("^%s*!?", ""):gsub("^/", "")
    local dir_part, partial = pattern:match("^(.*/)([^/]*)$")
    if not dir_part then
        dir_part, partial = "", pattern
    end

    local bufname = vim.api.nvim_buf_get_name(ctx.bufnr)
    local root = bufname ~= "" and vim.fs.dirname(bufname) or vim.fn.getcwd()
    local dir = vim.fs.joinpath(root, dir_part)
    local stat = vim.uv.fs_stat(dir)
    if not stat or stat.type ~= "directory" then
        return done()
    end

    -- replace only the segment after the last /
    local line, col = ctx.cursor[1] - 1, ctx.cursor[2]
    local range = {
        start = { line = line, character = col - #partial },
        ["end"] = { line = line, character = col },
    }

    for name, type in vim.fs.dir(dir) do
        if not (dir_part == "" and name == ".git") then
            local is_dir = type == "directory"
            local text = is_dir and name .. "/" or name
            items[#items + 1] = {
                label = text,
                filterText = name,
                kind = is_dir and Kind.Folder or Kind.File,
                textEdit = { newText = text, range = range },
                sortText = (is_dir and "0" or "1") .. name:lower(), -- directories first
            }
        end
    end
    done()
end

return source
