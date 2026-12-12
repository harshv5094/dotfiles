-- Binary (PowerShell Editor Services) installed by Mason (:MasonInstall powershell-editor-services).
-- Intentionally NOT added to mason-tool-installer's ensure_installed.

local function pses_bundle()
	local base = vim.fn.stdpath("data") .. "/mason/packages/powershell-editor-services"
	local bundled = base .. "/PowerShellEditorServices"
	if vim.uv.fs_stat(bundled .. "/Start-EditorServices.ps1") then
		return bundled
	end
	return base
end

local function pses_cmd()
	local bundle = pses_bundle()
	local cache = vim.fn.stdpath("cache")
	local command = table.concat({
		"& '" .. bundle .. "/Start-EditorServices.ps1'",
		"-BundledModulesPath '" .. bundle .. "'",
		"-LogPath '" .. cache .. "/powershell_es.log'",
		"-SessionDetailsPath '" .. cache .. "/powershell_es.session.json'",
		"-FeatureFlags @()",
		"-AdditionalModules @()",
		"-HostName nvim",
		"-HostProfileId 0",
		"-HostVersion 1.0.0",
		"-Stdio",
		"-LogLevel Normal",
	}, " ")

	local shell = (vim.fn.executable("pwsh") == 1) and "pwsh" or "powershell"
	return { shell, "-NoLogo", "-NoProfile", "-Command", command }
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
