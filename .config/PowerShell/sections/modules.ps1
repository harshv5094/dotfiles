# Import modules directly (inside try/catch) instead of probing with
# Get-Module -ListAvailable. The latter scans every module path on disk
# (~200 ms per call) while Import-Module on an already-loaded module is ~4 ms.

try
{
  Import-Module PSReadLine -ErrorAction Stop

  Set-PSReadLineOption -EditMode Emacs -BellStyle None
  # Predictions need a VT-capable console; skip quietly when output is redirected.
  try { Set-PSReadLineOption -PredictionSource History } catch { }
  Set-PSReadLineKeyHandler -Chord 'Ctrl+d' -Function DeleteChar
  Set-PSReadLineKeyHandler -Key Tab -Function Complete
  # Set-PSReadLineOption -PredictionViewStyle ListView
}
catch
{
  Write-Host "PSReadLine not found. Skipping readline configuration." -ForegroundColor Yellow
}

try
{
  Import-Module PSFzf -ErrorAction Stop
  Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
}
catch
{
  Write-Host "PSFzf not found. Install it with: Install-Module PSFzf -Scope CurrentUser" -ForegroundColor Yellow
}
