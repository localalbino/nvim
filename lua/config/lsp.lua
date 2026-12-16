-- Editor-side LSP behaviour: diagnostics display and buffer-local keymaps.
--
-- Neovim already provides these defaults whenever a server attaches:
--   K      hover docs              grn  rename              gra  code action
--   grr    references              gri  implementation      grt  type definition
--   gO     document symbols        <C-s> (insert) signature help
--   [d ]d  previous/next diagnostic   <C-w>d  diagnostic float

vim.diagnostic.config({
    severity_sort = true,
    underline = true,
    update_in_insert = false,
    -- Message text only on the cursor line; elsewhere just the underline and gutter sign.
    -- <leader>d opens the full message(s) in a float.
    virtual_text = { current_line = true, spacing = 2, source = "if_many", prefix = "●" },
    float = { border = "rounded", source = "if_many" },
    signs = {
        text = {
            [vim.diagnostic.severity.ERROR] = " ",
            [vim.diagnostic.severity.WARN] = " ",
            [vim.diagnostic.severity.INFO] = " ",
            [vim.diagnostic.severity.HINT] = "󰌵 ",
        },
    },
})

-- Inlay hints (inferred types, parameter names) on by default in every buffer whose server
-- supports them. Toggle with <leader>th or "Toggle Inlay Hints" in Search Everywhere.
vim.lsp.inlay_hint.enable(true)

vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("user_lsp_attach", { clear = true }),
    callback = function(args)
        local map = function(keys, fn, desc)
            vim.keymap.set("n", keys, fn, { buffer = args.buf, desc = "LSP: " .. desc })
        end

        map("gd", vim.lsp.buf.definition, "Go to definition")
        map("gD", vim.lsp.buf.declaration, "Go to declaration")
        map("<leader>d", vim.diagnostic.open_float, "Show line diagnostics") -- <leader>e is neo-tree
        map("<leader>q", vim.diagnostic.setloclist, "Diagnostics to location list")

        local client = vim.lsp.get_client_by_id(args.data.client_id)
        if client and client:supports_method("textDocument/inlayHint") then
            map("<leader>th", function()
                local on = not vim.lsp.inlay_hint.is_enabled()
                vim.lsp.inlay_hint.enable(on) -- global, so the choice carries to other buffers
                vim.notify("Inlay hints " .. (on and "on" or "off"), vim.log.levels.INFO, { title = "LSP" })
            end, "Toggle inlay hints")
        end
    end,
})
