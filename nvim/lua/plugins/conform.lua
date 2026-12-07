return {
    {
        "stevearc/conform.nvim",
        event = { "BufWritePre" },
        cmd = { "ConformInfo" },
        keys = {
            {
                "<leader>cf",
                function()
                    require("conform").format({ async = true })
                end,
                desc = "Format buffer",
            },
        },
        opts = {
            formatters_by_ft = {
                -- gofumpt matches the gopls setting in lsp.lua; its output is also valid gofmt
                go = { "goimports", "gofumpt" },
                javascript = { "prettier" },
                javascriptreact = { "prettier" },
                typescript = { "prettier" },
                typescriptreact = { "prettier" },
                python = { "ruff_organize_imports", "ruff_format" },
                rust = { "rustfmt" },
                -- Apple swift-format via the Swift 6 toolchain, same tool as `just format`
                swift = { "swift" },
                lua = { "stylua" },
                json = { "prettier" },
                jsonc = { "prettier" },
                yaml = { "prettier" },
                markdown = { "prettier" },
                html = { "prettier" },
                css = { "prettier" },
            },
            formatters = {
                -- gofumpt takes the Go version and module path from the go.mod of its working
                -- directory. Reading stdin it has no file path to search from, so without this it
                -- skips version-dependent rules whenever nvim was started outside the module.
                gofumpt = {
                    cwd = function(_, ctx)
                        return vim.fs.root(ctx.dirname, "go.mod")
                    end,
                },
            },
            format_on_save = {
                timeout_ms = 500,
                lsp_format = "fallback",
            },
        },
    },
}
