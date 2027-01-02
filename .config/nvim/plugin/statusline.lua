local ok, MiniStatusline = pcall(require, "mini.statusline")
if not ok then
	return
end

local icons = require("icons")
local multicursor = require("multicursor")

---------------------------------------------------------------------------
-- Diff (icons are kept; formatting happens in the MiniDiffUpdated event)
---------------------------------------------------------------------------

local diff = {
	{ key = "add", icon = icons.git.added },
	{ key = "change", icon = icons.git.modified },
	{ key = "delete", icon = icons.git.removed },
}

---------------------------------------------------------------------------
-- Summary formatters (documented MiniDiff / MiniGit update-event pattern)
---------------------------------------------------------------------------

local function format_diff_summary(data)
	local summary = vim.b[data.buf].minidiff_summary or {}
	local parts = {}
	for _, d in ipairs(diff) do
		local n = summary[d.key] or 0
		if n > 0 then
			parts[#parts + 1] = d.icon .. n
		end
	end
	vim.b[data.buf].minidiff_summary_string = table.concat(parts, " ")
end

local function format_git_summary(data)
	local summary = vim.b[data.buf].minigit_summary or {}
	vim.b[data.buf].minigit_summary_string = summary.head_name or ""
end

---------------------------------------------------------------------------
-- Statusline setup
---------------------------------------------------------------------------

-- `section_diff` and `section_diagnostics` prepend a space when `icon = ""`.
local function trim_left(s)
	return (s:gsub("^%s+", ""))
end

MiniStatusline.setup({
	content = {
		active = function()
			local mode, mode_hl = MiniStatusline.section_mode({ trunc_width = 120 })
			local git = MiniStatusline.section_git({ trunc_width = 40, icon = icons.git.branch })
			local diagnostics = trim_left(MiniStatusline.section_diagnostics({
				trunc_width = 75,
				icon = "",
				signs = {
					ERROR = icons.diagnostics.Error,
					WARN = icons.diagnostics.Warn,
					INFO = icons.diagnostics.Info,
					HINT = icons.diagnostics.Hint,
				},
			}))
			local filename = MiniStatusline.section_filename({ trunc_width = 140 })
			local diff_str = trim_left(MiniStatusline.section_diff({ trunc_width = 75, icon = "" }))
			local spell = vim.wo.spell and icons.kinds.Spell or ""
			local mc = multicursor.active() and (icons.misc.cursor .. " ") or ""
			local location = "%l:%c"

			return MiniStatusline.combine_groups({
				{ hl = mode_hl, strings = { icons.misc.nvim .. mode } },
				{ hl = "MiniStatuslineDevinfo", strings = { git, diagnostics } },
				"%<",
				{ hl = "MiniStatuslineFilename", strings = { filename } },
				"%=",
				{ hl = "MiniStatuslineFilename", strings = { diff_str } },
				{ hl = "MiniStatuslineDevinfo", strings = { spell, mc, "%p%%" } },
				{ hl = mode_hl, strings = { icons.misc.location .. location } },
			})
		end,
		inactive = function()
			return "%#MiniStatuslineInactive#%<%f%="
		end,
	},
})

---------------------------------------------------------------------------
-- Autocmds
---------------------------------------------------------------------------

local statusline_group = vim.api.nvim_create_augroup("my_statusline", { clear = true })

vim.api.nvim_create_autocmd("User", {
	group = statusline_group,
	pattern = "MiniDiffUpdated",
	callback = format_diff_summary,
})

vim.api.nvim_create_autocmd("User", {
	group = statusline_group,
	pattern = "MiniGitUpdated",
	callback = format_git_summary,
})
