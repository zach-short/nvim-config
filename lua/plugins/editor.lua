return {
  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    dependencies = { "hrsh7th/nvim-cmp" },
    config = function()
      local npairs = require("nvim-autopairs")
      local Rule = require("nvim-autopairs.rule")
      local cond = require("nvim-autopairs.conds")

      npairs.setup({
        check_ts = true,
        ts_config = {
          lua = { "string", "source" },
          javascript = { "string", "template_string" },
          typescript = { "string", "template_string" },
          tsx = { "string", "template_string" },
          jsx = { "string", "template_string" },
        },
        disable_filetype = { "TelescopePrompt", "spectre_panel" },
        fast_wrap = {
          map = '<M-e>',
          chars = { '{', '[', '(', '"', "'" },
          pattern = string.gsub([[ [%'%"%)%>%]%)%}%,] ]], '%s+', ''),
          offset = 0,
          end_key = '$',
          keys = 'qwertyuiopzxcvbnmasdfghjkl',
          check_comma = true,
          highlight = 'PmenuSel',
          highlight_grey = 'LineNr'
        },
      })

      -- Custom rules for JSX/TSX tag completion
      npairs.add_rules({
        -- Rule for JSX/TSX opening tags
        Rule("<", ">")
          :with_pair(function(opts)
            local line = opts.line
            local col = opts.col
            local char_before = line:sub(col - 1, col - 1)
            local char_after = line:sub(col, col)

            -- Don't pair if we're in a comparison
            if char_before:match("%w") and char_after:match("%w") then
              return false
            end

            return true
          end)
          :with_move(function(opts)
            return opts.char == ">"
          end)
          :use_key(">")
          :with_cr(cond.none())
          :with_del(cond.none()),

        -- Rule for self-closing JSX tags
        Rule("<", " />", {"javascriptreact", "typescriptreact", "jsx", "tsx"})
          :with_pair(function(opts)
            local line = opts.line
            local col = opts.col
            local next_chars = line:sub(col, col + 1)

            -- Check if we're starting a tag
            if next_chars:match("^%u") or next_chars:match("^%l") then
              return true
            end
            return false
          end)
          :with_move(function(opts)
            return opts.char == "/"
          end)
          :use_key("/"),

        -- Rule for closing JSX tags with component names
        Rule(">", "", {"javascriptreact", "typescriptreact", "jsx", "tsx"})
          :with_pair(function(opts)
            local line = opts.line
            local col = opts.col
            local before_cursor = line:sub(1, col - 1)

            -- Don't auto-close if this is a self-closing tag (ends with " /")
            if before_cursor:match("%s/$") then
              return false
            end

            -- Match opening tag pattern: <ComponentName or <div etc.
            local tag_match = before_cursor:match("<([%w%-%.]+)[^>]*$")
            if tag_match and not before_cursor:match("/<[^>]*$") then
              -- Don't auto-close self-closing HTML tags
              local self_closing = {"area", "base", "br", "col", "embed", "hr", "img",
                                  "input", "link", "meta", "param", "source", "track", "wbr"}
              for _, tag in ipairs(self_closing) do
                if tag_match:lower() == tag then
                  return false
                end
              end
              return true
            end
            return false
          end)
          :with_pair(function(opts)
            local line = opts.line
            local col = opts.col
            local before_cursor = line:sub(1, col - 1)
            local tag_match = before_cursor:match("<([%w%-%.]+)[^>]*$")

            if tag_match then
              return "</" .. tag_match .. ">"
            end
            return ""
          end)
          :replace_endpair(function(opts)
            local line = opts.line
            local col = opts.col
            local before_cursor = line:sub(1, col - 1)
            local tag_match = before_cursor:match("<([%w%-%.]+)[^>]*$")

            if tag_match then
              return "</" .. tag_match .. ">"
            end
            return ""
          end)
      })

      local cmp_autopairs = require("nvim-autopairs.completion.cmp")
      local cmp_ok, cmp = pcall(require, "cmp")
      if cmp_ok then
        cmp.event:on("confirm_done", cmp_autopairs.on_confirm_done())
      end
    end,
  },

  {
    "numToStr/Comment.nvim",
    keys = {
      { "gcc", mode = "n", desc = "Comment toggle current line" },
      { "gc", mode = { "n", "o" }, desc = "Comment toggle linewise" },
      { "gc", mode = "x", desc = "Comment toggle linewise (visual)" },
      { "gbc", mode = "n", desc = "Comment toggle current block" },
      { "gb", mode = { "n", "o" }, desc = "Comment toggle blockwise" },
      { "gb", mode = "x", desc = "Comment toggle blockwise (visual)" },
    },
    config = function()
      require("Comment").setup({
        padding = true,
        sticky = true,
        toggler = {
          line = "gcc",
          block = "gbc",
        },
        opleader = {
          line = "gc",
          block = "gb",
        },
        mappings = {
          basic = true,
          extra = true,
        },
        pre_hook = function(ctx)
          local U = require("Comment.utils")
          local location = nil
          if ctx.ctype == U.ctype.block then
            location = require("ts_context_commentstring.utils").get_cursor_location()
          elseif ctx.cmotion == U.cmotion.v or ctx.cmotion == U.cmotion.V then
            location = require("ts_context_commentstring.utils").get_visual_start_location()
          end

          return require("ts_context_commentstring.internal").calculate_commentstring({
            key = ctx.ctype == U.ctype.line and "__default" or "__multiline",
            location = location,
          })
        end,
      })
    end,
  },

  {
    "chentoast/marks.nvim",
    event = "VeryLazy",
    opts = {
      default_mappings = true,
      builtin_marks = { ".", "<", ">", "^" },
      cyclic = true,
      force_write_shada = false,
      refresh_interval = 250,
      sign_priority = { lower = 10, upper = 15, builtin = 8, bookmark = 20 },
    },
  },

  {
    "maxmellon/vim-jsx-pretty",
    ft = { "javascriptreact", "typescriptreact" },
  },

  {
    "roobert/tailwindcss-colorizer-cmp.nvim",
    ft = { "javascriptreact", "typescriptreact", "html", "css" },
    config = true,
  },

  {
    "3rd/image.nvim",
    ft = { "markdown", "vimwiki", "norg" }, -- Load on these filetypes and when opening image files
    cmd = { "ImageToggle" },
    event = "BufReadPost *.png,*.jpg,*.jpeg,*.gif,*.webp", -- Load when opening image files
    opts = {
      backend = "ascii", -- fallback that works without external dependencies
      integrations = {
        markdown = {
          enabled = true,
          clear_in_insert_mode = false,
          download_remote_images = true,
          only_render_image_at_cursor = false,
          filetypes = { "markdown", "vimwiki" },
        },
        neorg = {
          enabled = true,
          clear_in_insert_mode = false,
          download_remote_images = true,
          only_render_image_at_cursor = false,
          filetypes = { "norg" },
        },
      },
      max_width = 100,
      max_height = 12,
      max_width_window_percentage = nil,
      max_height_window_percentage = 50,
      window_overlap_clear_enabled = true,
      window_overlap_clear_ft_ignore = { "cmp_menu", "cmp_docs", "" },
      -- Enable image rendering for standalone image files
      hijack_file_patterns = { "*.png", "*.jpg", "*.jpeg", "*.gif", "*.webp", "*.avif" },
    },
  },
}
