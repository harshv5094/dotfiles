#Requires -Version 5.1
<#
.SYNOPSIS
    Deploy this dotfiles repository to the Windows user profile.

.DESCRIPTION
    Pick which configs to install and whether each one is a symlink or a copy.
    Existing targets are moved to a timestamped backup before being replaced.
    Creating symlinks needs an elevated shell or Developer Mode.

.PARAMETER Items
    Config names to install, for example nvim,opencode. "all" selects
    everything. When omitted, an interactive menu is shown.

.PARAMETER Method
    symlink or copy. When omitted, each selected config is asked individually
    with its default pre-filled.

.PARAMETER BackupRoot
    Where displaced files and directories are moved. Defaults to
    %USERPROFILE%\.dotfiles-backup.

.EXAMPLE
    pwsh -File .\install.ps1

.EXAMPLE
    pwsh -File .\install.ps1 -Items nvim,opencode -Method symlink
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string[]]$Items,

    [ValidateSet('symlink', 'copy')]
    [string]$Method,

    [string]$BackupRoot = (Join-Path $HOME '.dotfiles-backup')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

trap
{
    Write-Host "`n$($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

foreach ($name in 'LOCALAPPDATA', 'APPDATA', 'USERPROFILE')
{
    if (-not (Get-Item "Env:$name" -ErrorAction SilentlyContinue))
    {
        throw "$name is not set; this script is meant for Windows."
    }
}

if (-not (Test-Path -LiteralPath "$PSScriptRoot\.config"))
{
    throw "Run this script from the dotfiles repository (expected .config under $PSScriptRoot)."
}

$Documents = [Environment]::GetFolderPath('MyDocuments')
if (-not $Documents) { $Documents = Join-Path $env:USERPROFILE 'Documents' }

$BackupDir = Join-Path $BackupRoot (Get-Date -Format 'yyyyMMdd-HHmmss')
$script:DidBackup = $false

$configs = @(
    [pscustomobject]@{ Name = 'nvim';          Relative = '.config\nvim';          Target = (Join-Path $env:LOCALAPPDATA 'nvim');     Default = 'symlink'; Transform = $null;       Preserve = @() }
    [pscustomobject]@{ Name = 'emacs';         Relative = '.config\emacs';         Target = (Join-Path $env:APPDATA '.config\emacs'); Default = 'symlink'; Transform = $null;       Preserve = @() }
    [pscustomobject]@{ Name = 'PowerShell';    Relative = '.config\PowerShell';    Target = (Join-Path $Documents 'PowerShell');      Default = 'symlink'; Transform = $null;       Preserve = @() }
    [pscustomobject]@{ Name = 'zed';           Relative = '.config\zed';           Target = (Join-Path $env:APPDATA 'Zed');           Default = 'symlink'; Transform = $null;       Preserve = @() }
    [pscustomobject]@{ Name = 'lazygit';       Relative = '.config\lazygit';       Target = (Join-Path $env:APPDATA 'lazygit');       Default = 'symlink'; Transform = $null;       Preserve = @() }
    [pscustomobject]@{ Name = 'topgrade.toml'; Relative = '.config\topgrade.toml'; Target = (Join-Path $env:APPDATA 'topgrade.toml'); Default = 'symlink'; Transform = $null;       Preserve = @() }
    [pscustomobject]@{ Name = 'opencode';      Relative = '.config\opencode';      Target = (Join-Path $env:USERPROFILE '.config\opencode'); Default = 'symlink'; Transform = $null; Preserve = @('service.json') }
    [pscustomobject]@{ Name = '.gitconfig';    Relative = '.gitconfig';            Target = (Join-Path $env:USERPROFILE '.gitconfig'); Default = 'copy';    Transform = 'gitconfig'; Preserve = @() }
)

foreach ($config in $configs)
{
    $config | Add-Member -NotePropertyName Path -NotePropertyValue (Join-Path $PSScriptRoot $config.Relative)
}

function Resolve-Configs
{
    if ($Items)
    {
        $names = @($Items -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        if (-not $names.Count) { throw 'No configs selected.' }
        if ($names -contains 'all') { return $configs }

        $selected = New-Object System.Collections.Generic.List[object]
        foreach ($name in $names)
        {
            $config = $configs | Where-Object { $_.Name -eq $name }
            if (-not $config)
            {
                $valid = ($configs | ForEach-Object { $_.Name }) -join ', '
                throw "Unknown config '$name'. Valid names: $valid"
            }

            if (-not $selected.Contains($config)) { $selected.Add($config) | Out-Null }
        }
        return $selected
    }

    Write-Host 'Select configs to install:' -ForegroundColor Cyan
    Write-Host ('{0,4}  {1,-16} {2}' -f '#', 'Config', 'Default')
    for ($index = 0; $index -lt $configs.Count; $index++)
    {
        Write-Host ('{0,4}) {1,-16} {2}' -f ($index + 1), $configs[$index].Name, $configs[$index].Default)
    }

    while ($true)
    {
        $answer = Read-Host 'Numbers (comma separated), a = all, Enter = all'
        if ([string]::IsNullOrWhiteSpace($answer) -or $answer -match '^(a|all)$') { return $configs }

        $selected = New-Object System.Collections.Generic.List[object]
        $valid = $true

        foreach ($token in ($answer -split '[, ]+' | Where-Object { $_ }))
        {
            $number = 0
            if (-not [int]::TryParse($token, [ref]$number) -or $number -lt 1 -or $number -gt $configs.Count)
            {
                Write-Host "Invalid selection: $token" -ForegroundColor Yellow
                $valid = $false
                break
            }

            $config = $configs[$number - 1]
            if (-not $selected.Contains($config)) { $selected.Add($config) | Out-Null }
        }

        if ($valid -and $selected.Count) { return $selected }
    }
}

function Resolve-Method
{
    param($Config)

    if ($Method) { return $Method }

    while ($true)
    {
        $answer = Read-Host ('{0} - [s]ymlink or [c]opy? [{1}]' -f $Config.Name, $Config.Default.Substring(0, 1))
        switch ($answer.Trim().ToLowerInvariant())
        {
            '' { return $Config.Default }
            's' { return 'symlink' }
            'c' { return 'copy' }
            'symlink' { return 'symlink' }
            'copy' { return 'copy' }
            default { Write-Host 'Enter s or c.' -ForegroundColor Yellow }
        }
    }
}

function Assert-CanCreateSymlink
{
    $principal = New-Object Security.Principal.WindowsPrincipal ([Security.Principal.WindowsIdentity]::GetCurrent())
    if ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { return }

    $key = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock'
    $devMode = 0
    $properties = Get-ItemProperty -Path $key -ErrorAction SilentlyContinue
    if ($properties)
    {
        $value = $properties.PSObject.Properties['AllowDevelopmentWithoutDevLicense']
        if ($value) { $devMode = $value.Value }
    }
    if ($devMode -eq 1) { return }

    throw 'Creating symbolic links needs an elevated shell or Developer Mode. Enable Settings > System > For developers > Developer Mode, or re-run from an Administrator terminal.'
}

function Test-LinkTo
{
    param(
        [string]$Path,
        [string]$Source
    )

    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if (-not $item -or -not $item.LinkType) { return $false }

    $actual = @($item.Target)[0]
    if (-not $actual) { return $false }

    $actualFull = [System.IO.Path]::GetFullPath($actual).TrimEnd('\', '/')
    $sourceFull = [System.IO.Path]::GetFullPath($Source).TrimEnd('\', '/')
    return [string]::Equals($actualFull, $sourceFull, [StringComparison]::OrdinalIgnoreCase)
}

function Backup-Target
{
    param($Config)

    $destination = Join-Path $BackupDir $Config.Name
    New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
    Move-Item -LiteralPath $Config.Target -Destination $destination -Force
    $script:DidBackup = $true
    return $destination
}

function Get-ContentToInstall
{
    param($Config)

    $content = Get-Content -LiteralPath $Config.Path -Raw
    if ($Config.Transform -ne 'gitconfig') { return $content }

    $pattern = '(?m)^;\s*\[gpg\]\r?\n;\s*program\s*=\s*(.+)$'
    if ([regex]::IsMatch($content, $pattern))
    {
        return [regex]::Replace($content, $pattern, "[gpg]`n`tprogram = `$1")
    }

    Write-Warning "No commented [gpg] block found in $($Config.Path); copying it as-is."
    return $content
}

function Test-CopyCurrent
{
    param($Config)

    $item = Get-Item -LiteralPath $Config.Target -Force -ErrorAction SilentlyContinue
    if (-not $item -or $item.LinkType -or $item.PSIsContainer) { return $false }

    if ($Config.Transform -eq 'gitconfig')
    {
        return ((Get-Content -LiteralPath $Config.Target -Raw) -ceq (Get-ContentToInstall $Config))
    }

    return ((Get-FileHash -LiteralPath $Config.Target).Hash -eq (Get-FileHash -LiteralPath $Config.Path).Hash)
}

function Install-One
{
    param(
        $Config,
        [string]$InstallMethod
    )

    if ($InstallMethod -eq 'symlink' -and (Test-LinkTo $Config.Target $Config.Path)) { return 'unchanged' }
    if ($InstallMethod -eq 'copy' -and (Test-CopyCurrent $Config)) { return 'unchanged' }

    $existing = Get-Item -LiteralPath $Config.Target -Force -ErrorAction SilentlyContinue
    $backup = $null

    if ($existing -and $existing.LinkType)
    {
        if ($PSCmdlet.ShouldProcess($Config.Target, 'Remove existing link')) { Remove-Item -LiteralPath $Config.Target -Force }
    }
    elseif ($existing)
    {
        if ($PSCmdlet.ShouldProcess($Config.Target, 'Move existing target to backup')) { $backup = Backup-Target $Config }
    }

    if (-not $PSCmdlet.ShouldProcess($Config.Target, "Install as $InstallMethod")) { return 'would install' }

    if ($InstallMethod -eq 'symlink')
    {
        Assert-CanCreateSymlink
        New-Item -ItemType SymbolicLink -Path $Config.Target -Target $Config.Path | Out-Null
        $action = 'linked'
    }
    else
    {
        if ((Get-Item -LiteralPath $Config.Path -Force).PSIsContainer)
        {
            Copy-Item -LiteralPath $Config.Path -Destination $Config.Target -Recurse -Force
        }
        elseif ($Config.Transform -eq 'gitconfig')
        {
            $utf8 = New-Object System.Text.UTF8Encoding -ArgumentList $false
            [System.IO.File]::WriteAllText($Config.Target, (Get-ContentToInstall $Config), $utf8)
        }
        else
        {
            Copy-Item -LiteralPath $Config.Path -Destination $Config.Target -Force
        }
        $action = 'copied'
    }

    if ($backup -and $Config.Preserve.Count)
    {
        $destinationRoot = if ($InstallMethod -eq 'symlink') { $Config.Path } else { $Config.Target }
        foreach ($name in $Config.Preserve)
        {
            $old = Join-Path $backup $name
            $new = Join-Path $destinationRoot $name
            if ((Test-Path -LiteralPath $old) -and -not (Test-Path -LiteralPath $new))
            {
                Copy-Item -LiteralPath $old -Destination $new -Force
                Write-Host "  preserved $name" -ForegroundColor DarkGray
            }
        }
    }

    return $action
}

Write-Host "Deploying dotfiles from $PSScriptRoot" -ForegroundColor Cyan
Write-Host ''

$plan = foreach ($config in @(Resolve-Configs))
{
    $installMethod = Resolve-Method $config

    if ($config.Name -eq '.gitconfig' -and $installMethod -eq 'symlink')
    {
        Write-Warning '.gitconfig will be linked verbatim; commit signing needs the [gpg] program line uncommented in the repo.'
    }

    [pscustomobject]@{ Config = $config; Method = $installMethod; Action = '' }
}

foreach ($step in $plan)
{
    if (-not (Test-Path -LiteralPath $step.Config.Path))
    {
        throw "Source not found: $($step.Config.Path)"
    }
}

$linkNeeded = $plan | Where-Object { $_.Method -eq 'symlink' -and -not (Test-LinkTo $_.Config.Target $_.Config.Path) }
if ($linkNeeded -and -not $WhatIfPreference) { Assert-CanCreateSymlink }

foreach ($step in $plan)
{
    $step.Action = Install-One $step.Config $step.Method
}

Write-Host ''
$plan | Select-Object @{ Name = 'Name'; Expression = { $_.Config.Name } }, Method, Action |
    Format-Table -AutoSize | Out-String -Width 200 | Write-Host

if ($script:DidBackup) { Write-Host "Previous configs were moved to $BackupDir" }

if ($WhatIfPreference)
{
    Write-Host 'No changes were made (-WhatIf).'
}
else
{
    if ($plan | Where-Object { $_.Method -eq 'copy' })
    {
        Write-Host 'Copied items are snapshots; re-run the installer to refresh them.'
    }
    Write-Host 'Run Switch-Theme.ps1 to render the bat, Zed, and kitty themes.'
}
