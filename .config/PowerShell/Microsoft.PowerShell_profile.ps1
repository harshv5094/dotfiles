$ProfileRoot = Split-Path -Parent $PROFILE

. "$ProfileRoot\sections\executionpolicy.ps1"
. "$ProfileRoot\sections\modules.ps1"
. "$ProfileRoot\sections\functions.ps1"
. "$ProfileRoot\sections\aliases.ps1"
. "$ProfileRoot\sections\tools.ps1"

$env:EDITOR = "nvim"
$env:VISUAL = "nvim"
$env:PATH += ";$ProfileRoot\Scripts"

# password-store directory
[Environment]::SetEnvironmentVariable(
    "PASSWORD_STORE_DIR",
    "$HOME\.password",
    "User"
)
$env:PASSWORD_STORE_DIR = "$HOME\.password"
