-- Binary (PowerShell Editor Services) installed by Mason (:MasonInstall powershell-editor-services).
-- Installed automatically on Windows via mason-tool-installer (see plugin/lsp.lua).

local is_windows = vim.uv.os_uname().sysname == "Windows_NT"

-- base:       .../powershell-editor-services (holds PSScriptAnalyzer/PSReadLine)
-- script_dir: .../powershell-editor-services/PowerShellEditorServices (holds the launcher)
local function pses_paths()
	local base = vim.fn.stdpath("data") .. "/mason/packages/powershell-editor-services"
	local script_dir = base .. "/PowerShellEditorServices"
	if not vim.uv.fs_stat(script_dir .. "/Start-EditorServices.ps1") then
		script_dir = base
	end
	return base, script_dir
end

-- vim.fn.executable() cannot see the pwsh app-execution alias installed by the
-- Microsoft Store: the alias is a reparse point that neither vim.fn.executable()
-- nor fs_stat() can resolve. Read the alias target instead, and fall back to
-- the MSI install locations, so we prefer pwsh 7 over Windows PowerShell 5.1
-- (whose default "Restricted" policy blocks Start-EditorServices.ps1).
local function find_pwsh()
	if vim.fn.executable("pwsh") == 1 then
		return "pwsh"
	end
	for _, path in ipairs({
		(vim.env.ProgramFiles or "") .. "/PowerShell/7/pwsh.exe",
		(vim.env.ProgramFiles or "") .. "/PowerShell/7-preview/pwsh.exe",
	}) do
		if vim.fn.executable(path) == 1 then
			return path
		end
	end
	for dir in string.gmatch(vim.env.PATH or "", "[^;]+") do
		local alias = dir .. "/pwsh.exe"
		if vim.uv.fs_lstat(alias) then
			local target = vim.uv.fs_readlink(alias)
			if target and vim.fn.executable(target) == 1 then
				return target
			end
		end
	end
	return nil
end

local function pses_cmd()
	local base, script_dir = pses_paths()
	local cache = vim.fn.stdpath("cache")
	local command = table.concat({
		"& '" .. script_dir .. "/Start-EditorServices.ps1'",
		"-BundledModulesPath '" .. base .. "'",
		-- PSES treats LogPath as a directory and creates a per-session log inside it.
		"-LogPath '" .. cache .. "/powershell_es'",
		"-SessionDetailsPath '" .. cache .. "/powershell_es.session.json'",
		"-FeatureFlags @()",
		"-AdditionalModules @()",
		"-HostName nvim",
		"-HostProfileId 0",
		"-HostVersion 1.0.0",
		"-Stdio",
		"-LogLevel Information",
	}, " ")

	local shell = find_pwsh() or (is_windows and "powershell" or "pwsh")
	local cmd = { shell, "-NoLogo", "-NoProfile", "-NonInteractive" }
	-- Start-EditorServices.ps1 is a script, so a "Restricted" execution policy
	-- would prevent the server from booting even when pwsh is used.
	if is_windows then
		vim.list_extend(cmd, { "-ExecutionPolicy", "Bypass" })
	end
	vim.list_extend(cmd, { "-Command", command })
	return cmd
end

---@type vim.lsp.Config
return {
	cmd = pses_cmd(),
	filetypes = { "ps1", "psm1", "psd1" },
	root_markers = { "PSScriptAnalyzerSettings.psd1", ".git" },
	single_file_support = true,
	settings = {
		powershell = {
			codeFormatting = { Preset = "OTBS" },
		},
	},
}
