-- JS/TS, JSON, CSS, HTML, Markdown and YAML have no single standard formatter, so the tool is the
-- project's choice. These filetypes run only the formatter the project declares with a config
-- file, and are left untouched when it declares none.
--
-- Detection reuses each formatter's own `cwd`, which conform resolves to the directory holding
-- that tool's config file (for prettier this includes a "prettier" key in package.json).
---@param ... string formatter names, most preferred first
---@return fun(bufnr: integer): table
local function declared(...)
    local candidates = { ... }
    return function(bufnr)
        for _, name in ipairs(candidates) do
            if require("conform").get_formatter_info(name, bufnr).cwd then
                return { name, lsp_format = "never" }
            end
        end
        -- No LSP fallback either: ts_ls would otherwise reformat a project that declares nothing.
        return { lsp_format = "never" }
    end
end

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
        init = function()
            -- Escape hatch for a project whose style the rules below get wrong.
            vim.api.nvim_create_user_command("FormatDisable", function(args)
                if args.bang then
                    vim.b.disable_autoformat = true
                else
                    vim.g.disable_autoformat = true
                end
            end, { desc = "Disable format on save (! for this buffer only)", bang = true })
            vim.api.nvim_create_user_command("FormatEnable", function()
                vim.b.disable_autoformat = false
                vim.g.disable_autoformat = false
            end, { desc = "Re-enable format on save" })
        end,
        opts = {
            formatters_by_ft = {
                -- gofumpt matches the gopls setting in lsp.lua; its output is also valid gofmt
                go = { "goimports", "gofumpt" },
                python = { "ruff_organize_imports", "ruff_format" },
                rust = { "rustfmt" },
                -- Apple swift-format via the Swift 6 toolchain, same tool as `just format`
                swift = { "swift" },
                lua = { "stylua" },

                javascript = declared("biome", "prettier"),
                javascriptreact = declared("biome", "prettier"),
                typescript = declared("biome", "prettier"),
                typescriptreact = declared("biome", "prettier"),
                json = declared("biome", "prettier"),
                jsonc = declared("biome", "prettier"),
                css = declared("biome", "prettier"),
                -- Biome does not format these by default
                html = declared("prettier"),
                markdown = declared("prettier"),
                yaml = declared("prettier"),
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
            -- A filetype can override this, which an option passed to format_on_save could not be.
            default_format_opts = {
                lsp_format = "fallback",
            },
            format_on_save = function(bufnr)
                if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
                    return
                end
                return { timeout_ms = 500 }
            end,
        },
    },
}
