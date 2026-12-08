return {
    {
        "neovim/nvim-lspconfig",
        event = { "BufReadPre", "BufNewFile" },
        dependencies = {
            "mason.nvim",
            "williamboman/mason-lspconfig.nvim",
            "hrsh7th/cmp-nvim-lsp",
        },
        config = function()
            local capabilities = require("cmp_nvim_lsp").default_capabilities()

            vim.diagnostic.config({
                virtual_text = true,
                signs = true,
                underline = true,
                update_in_insert = false,
                severity_sort = true,
                float = {
                    border = "rounded",
                },
            })

            vim.api.nvim_create_autocmd("LspAttach", {
                group = vim.api.nvim_create_augroup("lsp-keymaps", { clear = true }),
                callback = function(ev)
                    local opts = { noremap = true, silent = true, buffer = ev.buf }

                    vim.keymap.set("n", "gD", vim.lsp.buf.declaration, opts)
                    vim.keymap.set("n", "gi", vim.lsp.buf.implementation, opts)
                    vim.keymap.set("n", "go", vim.lsp.buf.type_definition, opts)
                    vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)
                    vim.keymap.set("n", "gs", vim.lsp.buf.signature_help, opts)
                    vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)
                    vim.keymap.set("n", "<leader>lr", vim.lsp.buf.rename, opts)
                    vim.keymap.set({ "n", "v" }, "<leader>la", vim.lsp.buf.code_action, opts)
                end,
            })

            -- servers are started by mason-lspconfig's automatic_enable;
            -- these only extend their configs (:h vim.lsp.config)
            vim.lsp.config("*", {
                capabilities = capabilities,
            })

            vim.lsp.config("lua_ls", {
                settings = {
                    Lua = {
                        diagnostics = {
                            globals = { "vim" },
                        },
                        workspace = {
                            library = vim.api.nvim_get_runtime_file("", true),
                            checkThirdParty = false,
                        },
                        telemetry = {
                            enable = false,
                        },
                    },
                },
            })
        end,
    },

    {
        "williamboman/mason.nvim",
        cmd = "Mason",
        keys = { { "<leader>cm", "<cmd>Mason<cr>", desc = "Mason" } },
        build = ":MasonUpdate",
        opts = {
            ui = {
                icons = {
                    package_installed = "✓",
                    package_pending = "➜",
                    package_uninstalled = "✗",
                },
            },
        },
    },

    -- mason.nvim itself has no ensure_installed; this plugin provides it
    {
        "WhoIsSethDaniel/mason-tool-installer.nvim",
        dependencies = "williamboman/mason.nvim",
        event = "VeryLazy",
        opts = {
            ensure_installed = {
                -- Language servers
                "lua-language-server",
                "typescript-language-server",
                "clangd",

                -- Formatters
                "prettier",
                "black",
                "goimports",
                "stylua",
                "clang-format",
                "shfmt",

                -- Linters
                "eslint_d",
                "flake8",
                "golangci-lint",
                "luacheck",
                "markdownlint",
                "yamllint",
                "jsonlint",
                "shellcheck",
            },
        },
    },

    {
        "williamboman/mason-lspconfig.nvim",
        dependencies = "mason.nvim",
        opts = {
            ensure_installed = { "lua_ls", "ts_ls", "clangd" },
            -- stylua is a formatter (run by conform); its LSP mode crashes on startup.
            -- eslint LSP throws "Converting circular structure to JSON" on flat config
            -- with eslint-plugin-react; we lint via eslint_d (nvim-lint) instead.
            automatic_enable = { exclude = { "stylua", "eslint" } },
        },
    },
}
