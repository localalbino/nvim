-- Rust: rustaceanvim runs rust-analyzer (from rustup, so it always matches the active toolchain)
-- and adds Rust-specific commands; crates.nvim handles dependency versions in Cargo.toml.
-- rust_analyzer is deliberately NOT in mason/lspconfig: rustaceanvim starts it itself, and
-- having both would attach two servers. No nvim-dap is installed, so its debug features stay off.
return {
    {
        "mrcjkb/rustaceanvim",
        version = "^9",
        lazy = false, -- the plugin is already lazy internally (loads on ft=rust)
        init = function()
            vim.g.rustaceanvim = {
                server = {
                    on_attach = function(_, bufnr)
                        local map = function(keys, fn, desc)
                            vim.keymap.set("n", keys, fn, { buffer = bufnr, desc = "Rust: " .. desc })
                        end
                        map("K", function() vim.cmd.RustLsp({ "hover", "actions" }) end, "Hover actions")
                        map("gra", function() vim.cmd.RustLsp("codeAction") end, "Code action (grouped)")
                        map("<leader>rr", function() vim.cmd.RustLsp("runnables") end, "Runnables")
                        map("<leader>rt", function() vim.cmd.RustLsp("testables") end, "Testables")
                        map("<leader>rm", function() vim.cmd.RustLsp("expandMacro") end, "Expand macro")
                        map("<leader>rc", function() vim.cmd.RustLsp("openCargo") end, "Open Cargo.toml")
                        map("<leader>rd", function() vim.cmd.RustLsp("renderDiagnostic") end, "Render diagnostic")
                        map("<leader>re", function() vim.cmd.RustLsp("explainError") end, "Explain error")
                        map("<leader>rp", function() vim.cmd.RustLsp("parentModule") end, "Parent module")

                        -- Format on save: rust-analyzer's formatting runs rustfmt (and respects rustfmt.toml).
                        vim.api.nvim_create_autocmd("BufWritePre", {
                            group = vim.api.nvim_create_augroup("user_rust_format_" .. bufnr, { clear = true }),
                            buffer = bufnr,
                            desc = "rustfmt on save",
                            callback = function()
                                vim.lsp.buf.format({ bufnr = bufnr, name = "rust-analyzer", timeout_ms = 2000 })
                            end,
                        })
                    end,
                    default_settings = {
                        ["rust-analyzer"] = {
                            check = { command = "clippy" }, -- clippy lints on save instead of plain `cargo check`
                            cargo = { allFeatures = true },
                            procMacro = { enable = true },
                        },
                    },
                },
            }
        end,
    },

    {
        "saecki/crates.nvim",
        tag = "stable",
        event = { "BufRead Cargo.toml" },
        opts = {
            -- In-process LSP: completion, hover and code actions in Cargo.toml (blink picks these up via its lsp source).
            lsp = { enabled = true, actions = true, completion = true, hover = true },
        },
    },
}
