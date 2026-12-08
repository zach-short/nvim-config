return {
  {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = { "ConformInfo" },
    opts = {
      formatters_by_ft = {
        -- JavaScript/TypeScript
        javascript = { "prettier" },
        typescript = { "prettier" },
        javascriptreact = { "prettier" },
        typescriptreact = { "prettier" },

        -- Web
        html = { "prettier" },
        css = { "prettier" },
        scss = { "prettier" },
        json = { "prettier" },
        jsonc = { "prettier" },
        yaml = { "prettier" },
        markdown = { "prettier" },

        -- Python
        python = { "black" },

        -- Go
        go = { "goimports" },

        -- C/C++
        c = { "clang_format" },
        cpp = { "clang_format" },

        -- Shell
        sh = { "shfmt" },
        bash = { "shfmt" },
      },

      -- Format on save (replaces your autocmd)
      format_on_save = {
        timeout_ms = 500,
        lsp_fallback = true,
      },

      -- Formatter specific settings
      formatters = {
        prettier = {
          prepend_args = { "--single-quote", "--jsx-single-quote" },
        },
        black = {
          prepend_args = { "--fast" },
        },
        stylua = {
          prepend_args = { "--indent-type", "Spaces", "--indent-width", "2" },
        },
      },
    },

    keys = {
      {
        "<leader>cf",
        function()
          require("conform").format({ async = true, lsp_fallback = true })
        end,
        mode = { "n", "v" },
        desc = "Format buffer",
      },
    },
  },

  -- Linting with nvim-lint
  {
    "mfussenegger/nvim-lint",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      local lint = require("lint")

      -- Configure linters by filetype
      lint.linters_by_ft = {
        javascript = { "eslint_d" },
        typescript = { "eslint_d" },
        javascriptreact = { "eslint_d" },
        typescriptreact = { "eslint_d" },
        python = { "flake8" },
        go = { "golangcilint" },
        lua = { "luacheck" },
        markdown = { "markdownlint" },
        yaml = { "yamllint" },
        json = { "jsonlint" },
        sh = { "shellcheck" },
        bash = { "shellcheck" },
      }

      -- Only run linters whose executables are actually installed
      local function lint_available()
        -- Skip .env files: they're often detected as `sh`, so shellcheck flags
        -- every key with SC2034 "appears unused. Verify use (or export if used)".
        if vim.fn.expand("%:t"):match("%.env") then
          return
        end

        local names = lint.linters_by_ft[vim.bo.filetype] or {}
        local runnable = {}
        for _, name in ipairs(names) do
          local linter = lint.linters[name]
          if type(linter) == "function" then
            linter = linter()
          end
          local cmd = linter and linter.cmd
          if type(cmd) == "function" then
            cmd = cmd()
          end
          if cmd and vim.fn.executable(cmd) == 1 then
            table.insert(runnable, name)
          end
        end
        if #runnable > 0 then
          lint.try_lint(runnable)
        end
      end

      -- Create autocommand for linting
      local lint_augroup = vim.api.nvim_create_augroup("lint", { clear = true })

      vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
        group = lint_augroup,
        callback = lint_available,
      })

      -- Manual lint command
      vim.keymap.set("n", "<leader>cl", lint_available, { desc = "Trigger linting for current file" })
    end,
  },
}
