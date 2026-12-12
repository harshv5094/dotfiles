Set-Alias -Name grep -Value findstr
Set-Alias -Name cpa -Value Copy-ItemAll
Set-Alias -Name wgi -Value Install-WingetPackage
Set-Alias -Name wgr -Value Remove-WingetPackage
Set-Alias -Name wtc -Value wtconfig
Set-Alias -Name cpa -Value Remove-Item
Set-Alias -Name rma -Value Remove-ForceRecurse

function Install-PosixPkgs()
{
  winget install --id="BrechtSanders.WinLibs.POSIX.UCRT" -e
}

if (Get-Command eza -ErrorAction SilentlyContinue)
{
  function ezaList
  { eza -lg  --icons @args
  }
  function ezaListHidden
  { eza -lga --icons @args
  }
  Set-Alias -Name ll -Value ezaList -Option AllScope
  Set-Alias -Name lla -Value ezaListHidden -Option AllScope
}

if (Get-Command lazygit -ErrorAction SilentlyContinue)
{
  Set-Alias -Name lg -Value lazygit
}

if (Get-Command emacs -ErrorAction SilentlyContinue)
{
  function tmacs
  {
    emacs -nw @args
  }
}

if (Test-Path "$env:LOCALAPPDATA\mnvim")
{
  function mnvim
  {
    $previous = $env:NVIM_APPNAME
    $env:NVIM_APPNAME = "mnvim"
    try
    {
      nvim @args
    } finally
    {
      $env:NVIM_APPNAME = $previous
    }
  }
}
