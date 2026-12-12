# Keep Windows script execution working without an elevated shell.
#
# RemoteSigned is Microsoft's recommended client default: local scripts run,
# while scripts downloaded from the internet must be unblocked or signed first.
# "Restricted" (the Windows PowerShell 5.1 default) blocks everything,
# including PowerShell Editor Services' Start-EditorServices.ps1, which is what
# Neovim's powershell_es LSP launches.
#
# This file cannot fix the policy that prevents the profile itself from loading.
# If scripts are fully blocked, run this once from a terminal:
#   powershell -NoProfile -Command "Set-ExecutionPolicy -Scope CurrentUser RemoteSigned"

if ($PSVersionTable.PSEdition -ne 'Desktop' -and $env:OS -ne 'Windows_NT')
{
    return
}

$desired = 'RemoteSigned'

try
{
    if ((Get-ExecutionPolicy) -in @('Undefined', 'Restricted'))
    {
        Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy $desired -Force -ErrorAction Stop
    }
}
catch
{
    Write-Warning "Could not set the PowerShell execution policy to $desired. A Group Policy may be overriding it: $($_.Exception.Message)"
}

# Store/MSIX installations of PowerShell 7 virtualize Set-ExecutionPolicy, so
# Windows PowerShell 5.1 can still report "Restricted". Patch the real per-user
# policy through powershell.exe, where inline commands are allowed even while
# script files are blocked.
if ($PSVersionTable.PSEdition -eq 'Core' -and $env:OS -eq 'Windows_NT')
{
    $legacyKey = 'HKCU:\Software\Microsoft\PowerShell\1\ShellIds\Microsoft.PowerShell'
    $legacyPolicy = (Get-ItemProperty -LiteralPath $legacyKey -Name ExecutionPolicy -ErrorAction SilentlyContinue).ExecutionPolicy
    if ($legacyPolicy -notin @('RemoteSigned', 'Unrestricted', 'Bypass'))
    {
        $windowsPowerShell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        if (Test-Path -LiteralPath $windowsPowerShell)
        {
            try
            {
                & $windowsPowerShell -NoLogo -NoProfile -NonInteractive -Command "Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy $desired -Force" 2>$null
            }
            catch
            {
                Write-Warning "Could not update the Windows PowerShell execution policy: $($_.Exception.Message)"
            }
        }
    }
}
