-- nvim-treesitter (main branch). Parsers are compiled locally with the tree-sitter CLI,
-- which on Windows needs a C compiler on PATH (gcc from MSYS2 / clang / zig all work).
local ensure_installed = {
    "bash", "c", "diff", "gitcommit", "html", "javascript", "json", "lua", "luadoc",
    "markdown", "markdown_inline", "powershell", "python", "query", "regex", "rust", "toml",
    "typescript", "vim", "vimdoc", "yaml",
}

return {
    {
        "nvim-treesitter/nvim-treesitter",
        branch = "main",
        lazy = false, -- the main branch does not support lazy-loading
        build = ":TSUpdate",
        config = function()
            local ts = require("nvim-treesitter")
            ts.install(ensure_installed)

            local available = {}
            for _, lang in ipairs(ts.get_available()) do
                available[lang] = true
            end

            vim.api.nvim_create_autocmd("FileType", {
                group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
                callback = function(args)
                    local buf = args.buf
                    local lang = vim.treesitter.language.get_lang(args.match)
                    if not lang then
                        return
                    end

                    local function enable()
                        if not vim.api.nvim_buf_is_valid(buf) then
                            return
                        end
                        if pcall(vim.treesitter.start, buf, lang) then
                            vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
                        end
                    end

                    if vim.list_contains(ts.get_installed(), lang) then
                        enable()
                    elseif available[lang] then
                        -- Auto-install parsers for new languages the first time they are opened.
                        ts.install(lang):await(vim.schedule_wrap(enable))
                    end
                end,
            })
        end,
    },
}
