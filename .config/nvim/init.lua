-- Loading vim.loader: this'll cache the require modules
if vim.loader then
	vim.loader.enable()
end

-- Enable ui2 since v0.13 has fixes now
require("vim._core.ui2").enable({
	enable = true,
	msg = {
		targets = "cmd",
		-- Options related to dialog window.
		dialog = {
			height = 0.5,
		},
		-- Options related to msg window.
		msg = {
			height = 0.5,
		},
		-- Options related to message window.
		pager = {
			height = 0.4,
		},
	},
})

-- Bootstrap my config
require("options")
require("autocmds")
require("diagnostics")
require("keymaps")
require("pack")

---@param plugin_name string
---@return string
-- NOTE: A local function for just using `username/plugin_name` for github plugins in vim.pack
local function gh(plugin_name)
	return "https://github.com/" .. plugin_name
end

---@param plugin_name string
---@return string
-- NOTE: A local function for just using `username/plugin_name` for codeberg plugins in vim.pack
local function cb(plugin_name)
	return "https://codeberg.org/" .. plugin_name
end

-- Adding the plugins here so they can be installed/loaded
vim.pack.add({
	-- Coding
	{ src = gh("folke/trouble.nvim") },
	{ src = gh("b0o/SchemaStore.nvim") },
	{ src = gh("laytan/cloak.nvim") },
	{ src = gh("tpope/vim-fugitive") },

	-- Colorscheme
	{ src = gh("ellisonleao/gruvbox.nvim") },

	-- Editor
	{ src = gh("nvim-lua/plenary.nvim") },
	{ src = gh("MagicDuck/grug-far.nvim") },
	{ src = gh("kazhala/close-buffers.nvim") },
	{ src = gh("mbbill/undotree") },
	{ src = gh("folke/persistence.nvim") },

	-- Format
	{ src = gh("stevearc/conform.nvim") },

	-- Linter
	{ src = gh("mfussenegger/nvim-lint") },

	-- LSP
	{ src = gh("saghen/blink.cmp"), version = vim.version.range("1.*") },
	{ src = gh("moyiz/blink-emoji.nvim") },
	{ src = gh("folke/lazydev.nvim") },
	{ src = gh("mason-org/mason.nvim") },
	{ src = gh("WhoIsSethDaniel/mason-tool-installer.nvim") },

	-- Mini
	{ src = gh("nvim-mini/mini.nvim") },

	-- DAP
	{ src = cb("mfussenegger/nvim-dap") },
	{ src = gh("igorlfs/nvim-dap-view") },

	-- Treesitter
	{ src = gh("nvim-treesitter/nvim-treesitter") },
	{ src = gh("nvim-treesitter/nvim-treesitter-context") },
	{ src = gh("mks-h/treesitter-autoinstall.nvim") },

	-- UI
	{ src = gh("j-hui/fidget.nvim") },
	{ src = gh("folke/which-key.nvim") },
	{ src = gh("folke/todo-comments.nvim") },
	{ src = gh("MeanderingProgrammer/render-markdown.nvim") },
	{ src = gh("akinsho/bufferline.nvim") },
	{ src = gh("b0o/incline.nvim") },
})
