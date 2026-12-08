vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.termguicolors = true
vim.opt.mouse = "a"
vim.opt.clipboard = "unnamedplus"
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.hlsearch = true
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.softtabstop = 4
vim.opt.expandtab = true
vim.opt.smartindent = true
vim.opt.signcolumn = "yes:1"
vim.opt.scrollback = 100000

-- keep undo history across nvim restarts (undotree can browse old sessions)
vim.opt.undofile = true

vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.cursorline = true
vim.opt.breakindent = true

-- live preview of :s/../../ in a split
vim.opt.inccommand = "split"

-- ask to save instead of erroring on :q with unsaved changes
vim.opt.confirm = true

-- faster CursorHold / gitsigns / diagnostics updates (default 4000ms)
vim.opt.updatetime = 250

vim.api.nvim_create_autocmd("TextYankPost", {
	group = vim.api.nvim_create_augroup("highlight-yank", { clear = true }),
	callback = function()
		vim.highlight.on_yank({ timeout = 150 })
	end,
	desc = "Briefly highlight yanked text",
})

vim.opt.foldenable = false

vim.g.do_filetype_lua = 1
vim.filetype.add({
	extension = {
		tsx = "typescriptreact",
	},
})

-- .env files are detected as `sh`, so shellcheck flags every key with SC2034
-- "appears unused". Disable all diagnostics in env buffers (any source).
vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
	group = vim.api.nvim_create_augroup("no-env-diagnostics", { clear = true }),
	pattern = { ".env", ".env.*", "*.env", "*.env.*" },
	callback = function(ev)
		vim.diagnostic.enable(false, { bufnr = ev.buf })
	end,
	desc = "Silence diagnostics in .env files",
})
