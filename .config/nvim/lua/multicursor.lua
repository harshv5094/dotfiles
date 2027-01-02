local M = {}

local ns = vim.api.nvim_create_namespace("nvim.multicursor")

---@return boolean
function M.active()
	return #vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, { limit = 1 }) > 0
end

function M.notify()
	vim.notify("Multicursor: " .. (M.active() and "set" or "cleared"))
end

function M.toggle()
	local count = vim.v.count > 0 and tostring(vim.v.count) or ""
	vim.cmd("normal! " .. count .. "Q")
	M.notify()
end

return M
