#Requires -Version 5.1
<#
.SYNOPSIS
    Switches application themes to match Windows' current Light/Dark mode setting.

.DESCRIPTION
    Port of a Hyprland/rofi theme-switcher to Windows PowerShell. Instead of an
    interactive rofi menu, the theme is chosen automatically from the Windows
    "Choose your color" setting (Settings > Personalization > Colors), which is
    read from the registry. This script only reads that setting — actually
    switching Windows' own Light/Dark mode is left to PowerToys' Light Switch
    module, so the two don't fight over the same registry keys.

    Themes are expected at: $HOME\.config\themes\<light|dark>\theme.env
    Shared templates live at: $HOME\.config\themes\templates\*.tmpl
    Templates are rendered with values from theme.env into the target files.

.PARAMETER Mode
    'Auto' (default) detects the current Windows theme. 'Light' or 'Dark' forces one.

.PARAMETER Watch
    Keeps running and re-applies the theme whenever Windows' Light/Dark setting changes.

.EXAMPLE
    .\Switch-Theme.ps1
    .\Switch-Theme.ps1 -Mode Dark
    .\Switch-Theme.ps1 -Watch
#>

[CmdletBinding()]
param(
  [ValidateSet('Auto', 'Light', 'Dark')]
  [string]$Mode = 'Auto',

  [switch]$Watch
)

# --- Configuration ---
$ThemesDir = Join-Path $HOME '.config\themes'
$TemplatesDir = Join-Path $ThemesDir 'templates'

# Map of template filename -> destination path on this machine.
# Adjust WindowsTerminal path if you're using the Store vs. portable build.
$Targets = @{
  'windows-terminal.json.tmpl' = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json"
  'lazygit.yml.tmpl'           = "$env:LOCALAPPDATA\lazygit\config.yml"
  'btop.theme.tmpl'            = "$HOME\.config\btop\themes\current.theme"
}

$PersonalizeKey = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize'

# --- Pre-flight check ---
if (-not (Test-Path $ThemesDir))
{
  Write-Host "Themes directory not found: $ThemesDir" -ForegroundColor Yellow
  Write-Host "Copy your theme folders there first, e.g.:" -ForegroundColor Yellow
  Write-Host "  $ThemesDir\dark\"  -ForegroundColor Yellow
  Write-Host "  $ThemesDir\light\" -ForegroundColor Yellow
  exit 1
}

# --- Functions ---

function Get-WindowsThemeMode
{
  <# Reads the OS "app mode" (light/dark) from the registry. #>
  try
  {
    $val = Get-ItemPropertyValue -Path $PersonalizeKey -Name AppsUseLightTheme -ErrorAction Stop
    if ($val -eq 1)
    { 'light' 
    } else
    { 'dark' 
    }
  } catch
  {
    'light'
  }
}

function Resolve-ThemeName
{
  param([string]$RequestedMode)
  if ($RequestedMode -eq 'Auto')
  { return Get-WindowsThemeMode
  }
  return $RequestedMode.ToLower()
}

function Show-ThemeNotification
{
  param([string]$Title, [string]$Message)
  if (Get-Module -ListAvailable -Name BurntToast)
  {
    Import-Module BurntToast -ErrorAction SilentlyContinue
    New-BurntToastNotification -Text $Title, $Message
  } else
  {
    Write-Host "$Title - $Message"
  }
}

function Get-ThemeVars
{
  param([string]$Path)
  $vars = @{}
  foreach ($line in Get-Content -LiteralPath $Path)
  {
    if ($line -match '^\s*(#|$)') { continue }
    $idx = $line.IndexOf('=')
    if ($idx -lt 1) { continue }
    $key = $line.Substring(0, $idx).Trim()
    $value = $line.Substring($idx + 1).Trim()
    $vars[$key] = $value
  }
  return $vars
}

function Render-Template
{
  param([string]$TemplatePath, [string]$TargetPath, [hashtable]$Vars)
  $content = Get-Content -Raw -LiteralPath $TemplatePath
  $rendered = [regex]::Replace($content, '\{\{(\w+)\}\}', {
      param($match)
      $key = $match.Groups[1].Value
      if ($Vars.ContainsKey($key)) { $Vars[$key] } else { $match.Value }
    })

  if ($rendered -match '\{\{\w+\}\}')
  {
    Write-Warning "Unreplaced placeholder in template: $TemplatePath"
  }

  $targetDir = Split-Path $TargetPath -Parent
  if ($targetDir -and -not (Test-Path $targetDir))
  {
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
  }
  [System.IO.File]::WriteAllText($TargetPath, $rendered)
}

function Render-ThemeFiles
{
  param([hashtable]$Vars)
  foreach ($tmpl in $Targets.Keys)
  {
    $source = Join-Path $TemplatesDir $tmpl
    if (Test-Path $source)
    {
      Render-Template -TemplatePath $source -TargetPath $Targets[$tmpl] -Vars $Vars
    }
  }
}

function Update-Bat
{
  param([string]$BatTheme)
  if ((Get-Command bat -ErrorAction SilentlyContinue) -and $BatTheme)
  {
    $configFile = "$HOME\.config\bat\config"
    if (Test-Path $configFile)
    {
      (Get-Content $configFile) -replace '--theme=.*', "--theme=`"$BatTheme`"" |
        Set-Content $configFile
      bat cache --build | Out-Null
    }
  }
}

function Update-Emacs
{
  param([string]$EmacsTheme)
  if ((Get-Command emacs -ErrorAction SilentlyContinue) -and $EmacsTheme)
  {
    foreach ($f in @("$HOME\.config\emacs\init.el", "$HOME\.config\emacs\README.org"))
    {
      if (Test-Path $f)
      {
        (Get-Content $f) -replace "\(load-theme '[^']+ t\)", "(load-theme '$EmacsTheme t)" |
          Set-Content $f
      }
    }
    if (Get-Command emacsclient -ErrorAction SilentlyContinue)
    {
      emacsclient -e "(progn (mapc #'disable-theme custom-enabled-themes) (load-theme '$EmacsTheme t))" 2>$null | Out-Null
    }
  }
}

# --- Main ---

function Invoke-ThemeSwitch
{
  param([string]$RequestedMode)

  $theme = Resolve-ThemeName -RequestedMode $RequestedMode
  $envFile = Join-Path $ThemesDir "$theme\theme.env"

  if (-not (Test-Path $envFile))
  {
    Write-Warning "No theme.env found for theme '$theme' at $envFile"
    return
  }

  $vars = Get-ThemeVars -Path $envFile
  $BatTheme = $vars['bat_theme']
  $EmacsTheme = $vars['emacs_theme']

  Render-ThemeFiles -Vars $vars
  Update-Bat -BatTheme $BatTheme
  Update-Emacs -EmacsTheme $EmacsTheme

  Show-ThemeNotification -Title 'Theme Switcher' -Message "Switched to $theme"
}

if ($Watch)
{
  Write-Host "Watching Windows theme changes (Ctrl+C to stop)..."
  $lastTheme = $null
  while ($true)
  {
    $current = Get-WindowsThemeMode
    if ($current -ne $lastTheme)
    {
      Invoke-ThemeSwitch -RequestedMode 'Auto'
      $lastTheme = $current
    }
    Start-Sleep -Seconds 5
  }
} else
{
  Invoke-ThemeSwitch -RequestedMode $Mode
}
