vim.filetype.add({
	pattern = {
		-- Lua patterns, matched on the filename (or full path if the pattern contains "/")
		["bash%-fc[%-%.].*"] = "bash",
		-- Borrowed from LazyVim. Mark huge files to disable features later.
		[".*"] = function(path, bufnr)
			return vim.bo[bufnr]
					and vim.bo[bufnr].filetype ~= "bigfile"
					and path
					and vim.fn.getfsize(path) > (1024 * 500) -- 500 KB
					and "bigfile"
				or nil
		end,
	},
})
