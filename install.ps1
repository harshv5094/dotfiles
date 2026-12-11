#Requires -Version 5.1
<#
.SYNOPSIS
    Deploy this dotfiles repository to the Windows user profile.

.DESCRIPTION
    Symlinks the configs that support it and copies .gitconfig. Targets that
    already exist as real files or directories are moved to a timestamped
    backup before being replaced.

    Symlinks require an elevated shell or Windows Developer Mode.

.PARAMETER Force
    Allow replacing targets that exist but are not symlinks/junctions. They are
    moved to the backup folder first.

.PARAMETER BackupRoot
    Where displaced files and directories are moved. Defaults to
    %USERPROFILE%\.dotfiles-backup.

.EXAMPLE
    pwsh -File .\install.ps1 -WhatIf

.EXAMPLE
    pwsh -File .\install.ps1 -Force
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [switch]$Force,

    [string]$BackupRoot = (Join-Path $HOME '.dotfiles-backup')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

trap
{
    Write-Host ''
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}

$RepoRoot = $PSScriptRoot
$Documents = [Environment]::GetFolderPath('MyDocuments')
$RunStamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$BackupDir = Join-Path $BackupRoot $RunStamp
$script:Results = New-Object System.Collections.Generic.List[object]
$script:DidBackup = $false

function Add-Result
{
    param(
        [string]$Name,
        [string]$Action,
        [string]$Detail
    )

    $script:Results.Add([pscustomobject]@{
            Name   = $Name
            Action = $Action
            Detail = $Detail
        }) | Out-Null
}

function Test-CanCreateSymlink
{
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal -ArgumentList $identity
    if ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
    {
        return $true
    }

    $key = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock'
    $devMode = Get-ItemProperty -Path $key -Name AllowDevelopmentWithoutDevLicense -ErrorAction SilentlyContinue
    return ($null -ne $devMode -and $devMode.AllowDevelopmentWithoutDevLicense -eq 1)
}

function Assert-CanCreateSymlink
{
    if (Test-CanCreateSymlink) { return }

    throw @'
Creating symbolic links needs an elevated shell or Developer Mode.

Enable Settings > System > For developers > Developer Mode, or re-run this
script from an Administrator terminal.
'@
}

function New-DotfileLink
{
    param(
        [string]$Path,
        [string]$Target
    )

    Assert-CanCreateSymlink

    $parent = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $parent))
    {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }

    New-Item -ItemType SymbolicLink -Path $Path -Target $Target | Out-Null
}

function Test-LinkMatches
{
    param(
        [string]$Path,
        [string]$ExpectedTarget
    )

    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if (-not $item -or -not $item.LinkType) { return $false }

    $actual = $item.Target
    if ($actual -is [array]) { $actual = $actual[0] }
    if (-not $actual) { return $false }

    $actualFull = [System.IO.Path]::GetFullPath($actual).TrimEnd('\', '/')
    $expectedFull = [System.IO.Path]::GetFullPath($ExpectedTarget).TrimEnd('\', '/')
    return [string]::Equals($actualFull, $expectedFull, [StringComparison]::OrdinalIgnoreCase)
}

function Move-ToBackup
{
    param(
        [string]$Path,
        [string]$Name
    )

    $destination = Join-Path $BackupDir $Name
    New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
    Move-Item -LiteralPath $Path -Destination $destination -Force
    $script:DidBackup = $true
    return $destination
}

function Invoke-LinkItem
{
    param([pscustomobject]$Item)

    if (-not (Test-Path -LiteralPath $Item.Source))
    {
        throw "Source not found: $($Item.Source)"
    }

    $targetItem = Get-Item -LiteralPath $Item.Target -Force -ErrorAction SilentlyContinue

    if ($targetItem -and $targetItem.LinkType)
    {
        if (Test-LinkMatches -Path $Item.Target -ExpectedTarget $Item.Source)
        {
            Add-Result -Name $Item.Name -Action 'unchanged' -Detail 'already links to the repo'
            return
        }

        if ($PSCmdlet.ShouldProcess($Item.Target, 'Replace stale link'))
        {
            Assert-CanCreateSymlink
            Remove-Item -LiteralPath $Item.Target -Force
            New-DotfileLink -Path $Item.Target -Target $Item.Source
            Add-Result -Name $Item.Name -Action 'relinked' -Detail 'replaced a stale link'
        }
        else
        {
            Add-Result -Name $Item.Name -Action 'would relink' -Detail 'stale link'
        }
        return
    }

    if ($targetItem)
    {
        if (-not $Force -and -not $WhatIfPreference)
        {
            throw "Target exists and is not a link: $($Item.Target)`nRe-run with -Force to move it to $BackupRoot (timestamped subfolder) and continue."
        }

        if ($PSCmdlet.ShouldProcess($Item.Target, 'Back up, then create symlink'))
        {
            Assert-CanCreateSymlink
            $backup = Move-ToBackup -Path $Item.Target -Name $Item.Name
            New-DotfileLink -Path $Item.Target -Target $Item.Source
            Add-Result -Name $Item.Name -Action 'replaced' -Detail "backed up to $backup"
        }
        else
        {
            Add-Result -Name $Item.Name -Action 'would replace' -Detail 'backup, then link'
        }
        return
    }

    if ($PSCmdlet.ShouldProcess($Item.Target, 'Create symbolic link'))
    {
        New-DotfileLink -Path $Item.Target -Target $Item.Source
        Add-Result -Name $Item.Name -Action 'linked' -Detail $Item.Source
    }
    else
    {
        Add-Result -Name $Item.Name -Action 'would link' -Detail $Item.Source
    }
}

function Install-GitConfig
{
    $source = Join-Path $RepoRoot '.gitconfig'
    $target = Join-Path $env:USERPROFILE '.gitconfig'

    if (-not (Test-Path -LiteralPath $source))
    {
        throw "Source not found: $source"
    }

    $content = Get-Content -LiteralPath $source -Raw
    $pattern = '(?m)^;\s*\[gpg\]\r?\n;\s*program\s*=\s*(.+)$'
    if ([regex]::IsMatch($content, $pattern))
    {
        $content = [regex]::Replace($content, $pattern, "[gpg]`n`tprogram = `$1")
    }
    else
    {
        Write-Warning "No commented [gpg] block found in $source; copying it as-is."
    }

    $existing = Get-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
    if ($existing -and $existing.LinkType)
    {
        if ($PSCmdlet.ShouldProcess($target, 'Replace link with a regular copy'))
        {
            Remove-Item -LiteralPath $target -Force
        }
        $existing = $null
    }

    if ($existing -and -not $existing.PSIsContainer)
    {
        $current = Get-Content -LiteralPath $target -Raw
        if ($current -ceq $content)
        {
            Add-Result -Name '.gitconfig' -Action 'unchanged' -Detail 'content already matches'
            return
        }
    }

    if ($PSCmdlet.ShouldProcess($target, 'Copy .gitconfig with Windows GnuPG enabled'))
    {
        if (Test-Path -LiteralPath $target)
        {
            $backup = Move-ToBackup -Path $target -Name '.gitconfig'
            $detail = "backed up to $backup"
        }
        else
        {
            $detail = 'created'
        }

        $utf8 = New-Object System.Text.UTF8Encoding -ArgumentList $false
        [System.IO.File]::WriteAllText($target, $content, $utf8)
        Add-Result -Name '.gitconfig' -Action 'copied' -Detail $detail
    }
    else
    {
        Add-Result -Name '.gitconfig' -Action 'would copy' -Detail 'Windows GnuPG block enabled'
    }
}

foreach ($variable in 'LOCALAPPDATA', 'APPDATA', 'USERPROFILE')
{
    if (-not (Get-Item "Env:$variable" -ErrorAction SilentlyContinue))
    {
        throw "$variable is not set; this script is meant for Windows."
    }
}

if (-not (Test-Path -LiteralPath (Join-Path $RepoRoot '.config')))
{
    throw "Run this script from the dotfiles repository (expected .config under $RepoRoot)."
}

Write-Host "Deploying dotfiles from $RepoRoot"
Write-Host ''

$items = @(
    [pscustomobject]@{
        Name   = 'nvim'
        Source = (Join-Path $RepoRoot '.config\nvim')
        Target = (Join-Path $env:LOCALAPPDATA 'nvim')
    }
    [pscustomobject]@{
        Name   = 'PowerShell'
        Source = (Join-Path $RepoRoot '.config\PowerShell')
        Target = (Join-Path $Documents 'PowerShell')
    }
    [pscustomobject]@{
        Name   = 'zed'
        Source = (Join-Path $RepoRoot '.config\zed')
        Target = (Join-Path $env:APPDATA 'Zed')
    }
    [pscustomobject]@{
        Name   = 'lazygit'
        Source = (Join-Path $RepoRoot '.config\lazygit')
        Target = (Join-Path $env:APPDATA 'lazygit')
    }
    [pscustomobject]@{
        Name   = 'topgrade.toml'
        Source = (Join-Path $RepoRoot '.config\topgrade.toml')
        Target = (Join-Path $env:APPDATA 'topgrade.toml')
    }
)

# Validate the -Force and symlink-privilege requirements before changing
# anything, so an unelevated run cannot move a config away and then fail to
# link it back.
foreach ($item in $items)
{
    $targetItem = Get-Item -LiteralPath $item.Target -Force -ErrorAction SilentlyContinue
    if ($targetItem -and -not $targetItem.LinkType -and -not $Force -and -not $WhatIfPreference)
    {
        throw "Target exists and is not a link: $($item.Target)`nRe-run with -Force to move it to $BackupRoot (timestamped subfolder) and continue."
    }
}

$linkChangeNeeded = $false
foreach ($item in $items)
{
    $targetItem = Get-Item -LiteralPath $item.Target -Force -ErrorAction SilentlyContinue
    if (-not $targetItem -or -not $targetItem.LinkType -or
        -not (Test-LinkMatches -Path $item.Target -ExpectedTarget $item.Source))
    {
        $linkChangeNeeded = $true
        break
    }
}

if ($linkChangeNeeded -and -not $WhatIfPreference)
{
    Assert-CanCreateSymlink
}

foreach ($item in $items)
{
    Invoke-LinkItem -Item $item
}

Install-GitConfig

Write-Host ''
$script:Results | Format-Table -AutoSize | Out-String -Width 200 | Write-Host

if ($script:DidBackup)
{
    Write-Host "Previous configs were moved to $BackupDir"
}

if ($WhatIfPreference)
{
    Write-Host 'No changes were made (-WhatIf).'
}
else
{
    Write-Host 'Run Switch-Theme.ps1 once to render the bat, Zed, and kitty themes.'
}
