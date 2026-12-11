#Requires -Version 5.1
# SCRIPT NAME: tuitube
# AUTHOR: Harsh Vyapari (@harshv5094)

$HistoryFile = Join-Path $env:USERPROFILE '.tuitube.txt'
$LegacyHistoryFile = Join-Path $env:USERPROFILE '.ytsearch.txt'
$DefaultAudioDir = Join-Path $env:USERPROFILE 'Music'
$DefaultVideoDir = Join-Path $env:USERPROFILE 'Videos'

# Migrate the old history file once, so existing entries are kept.
if (-not (Test-Path -LiteralPath $HistoryFile) -and (Test-Path -LiteralPath $LegacyHistoryFile))
{
  Move-Item -LiteralPath $LegacyHistoryFile -Destination $HistoryFile -ErrorAction SilentlyContinue
}

function Show-Usage
{
  Write-Host @'
Usage: tuitube [<query>]
       tuitube -h|--history [filter]
       tuitube -l|--lofi
       tuitube -d|--download [<query|url>] [-p|--path]
       tuitube -h|--history -d|--download [filter] [-p|--path]

Run tuitube without a query to be prompted for one.

Options:
  -h, --history   Pick from saved history
  -l, --lofi      List Lofi Girl's live streams
  -d, --download  Download the selected item
  -p, --path      Choose the folder with fzf (default: ~\Music audio, ~\Videos video)
      --help      Show this help

Examples:
  tuitube                         Prompt for a search
  tuitube lofi hip hop radio      Search and play
  tuitube --history chill         Pick from history, pre-filtered
  tuitube --download <query|url>  Download audio or video
'@
}

# Function to fetch search results
function Search-YouTube
{
  param([string]$SearchQuery)

  yt-dlp "ytsearch6:$SearchQuery" `
    --flat-playlist `
    --print "%(id)s|%(title)s|%(channel)s|%(duration_string)s" `
    --playlist-end 6 `
    --skip-download `
    --quiet
}

# Lofi Girl's live streams tab (UCSJ4gkVC6NrvII8umztf0Ow).
$LofiStreamsUrl = 'https://www.youtube.com/channel/UCSJ4gkVC6NrvII8umztf0Ow/streams'

# Function to fetch the currently live streams
function Search-LofiStreams
{
  yt-dlp --flat-playlist `
    --match-filter "live_status = is_live" `
    --print "%(id)s|%(title)s" `
    --skip-download `
    --quiet `
    $LofiStreamsUrl
}

function Select-HistoryItem
{
  param(
    [string]$Filter,
    [string]$Action
  )

  $lines = @(Get-Content -LiteralPath $HistoryFile)
  [array]::Reverse($lines)

  # Newest first; tab-split so titles containing " - " stay intact.
  $rows = foreach ($line in $lines)
  {
    if ($line -match '^(.*)\s+-\s+(https?://\S+)$')
    {
      "$($matches[1])`t$($matches[2])"
    }
  }

  if (-not $rows)
  {
    return $null
  }

  $fzfArgs = @(
    '--delimiter', '\t',
    '--with-nth', '1',
    '--preview', 'powershell -NoProfile -Command "Write-Host \"Title: {1}\"; Write-Host \"URL: {2}\""',
    '--preview-window', 'bottom',
    '--height', '80%',
    '--layout', 'reverse',
    '--header', "Select saved video to $Action (Ctrl-C to cancel)"
  )

  if ($Filter)
  {
    $fzfArgs += @('--query', $Filter)
  }

  $rows | fzf @fzfArgs
}

function Select-MediaType
{
  @('Audio (mp3)', 'Video (mp4)') | fzf `
    --height '40%' `
    --layout reverse `
    --prompt 'Format> ' `
    --header 'Download as (Ctrl-C to cancel)'
}

function Select-DownloadDirectory
{
  Push-Location $env:USERPROFILE
  try
  {
    $selected = fzf `
      --walker=dir `
      --walker-root $env:USERPROFILE `
      --height '80%' `
      --layout reverse `
      --print-query `
      --prompt 'Folder> ' `
      --header 'Select a folder or type a path (Ctrl-C to cancel)'
  }
  finally
  {
    Pop-Location
  }

  if (-not $selected)
  {
    return $null
  }

  $lines = @($selected)
  $typed = if ($lines.Count -ge 1) { [string]$lines[0] } else { '' }
  $choice = if ($lines.Count -ge 2) { [string]$lines[1] } else { '' }

  if ($choice)
  {
    return $choice
  }
  if ($typed)
  {
    return $typed
  }
  return $null
}

function Resolve-DownloadDirectory
{
  param([string]$InputPath)

  if ([string]::IsNullOrWhiteSpace($InputPath))
  {
    $InputPath = $env:USERPROFILE
  }

  $dir = $InputPath.Trim()
  if ($dir.StartsWith('~'))
  {
    $dir = $env:USERPROFILE + $dir.Substring(1)
  }

  if (-not [System.IO.Path]::IsPathRooted($dir))
  {
    $dir = Join-Path $env:USERPROFILE $dir
  }

  $dir = [System.IO.Path]::GetFullPath($dir)

  if (-not (Test-Path -LiteralPath $dir -PathType Container))
  {
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
  }

  return $dir
}

function Download-Audio
{
  param(
    [string]$Url,
    [string]$Directory
  )

  Write-Host "Downloading audio to: $Directory"
  $output = Join-Path $Directory '%(title)s.%(ext)s'

  yt-dlp -x `
    --audio-format mp3 `
    --audio-quality 0 `
    --convert-thumbnails jpg `
    --ppa "ThumbnailsConvertor+ffmpeg_o:-vf crop='ih:ih'" `
    --embed-thumbnail `
    --embed-metadata `
    --sponsorblock-remove all `
    --parse-metadata "%(title)s:%(title)s" `
    --parse-metadata "%(artist)s:%(artist)s" `
    --output $output `
    $Url
}

function Download-Video
{
  param(
    [string]$Url,
    [string]$Directory
  )

  Write-Host "Downloading video to: $Directory"
  $output = Join-Path $Directory '%(title)s.%(ext)s'

  yt-dlp -f "bv*+ba/b" `
    --merge-output-format mp4 `
    --convert-thumbnails jpg `
    --embed-thumbnail `
    --embed-metadata `
    --sponsorblock-remove all `
    --output $output `
    $Url
}

$Mode = 'search'
$ModeSet = $false
$Download = $false
$ChoosePath = $false
$QueryParts = @()
$EndOfOptions = $false

for ($i = 0; $i -lt $args.Count; $i++)
{
  $arg = [string]$args[$i]

  if ($EndOfOptions)
  {
    $QueryParts += $arg
    continue
  }

  switch -Regex ($arg)
  {
    '^(-h|--history)$'
    {
      if ($ModeSet -and $Mode -ne 'history')
      {
        Write-Host 'Error: only one of --history or --lofi can be used.' -ForegroundColor Red
        exit 1
      }
      $Mode = 'history'
      $ModeSet = $true
    }
    '^(-l|--lofi)$'
    {
      if ($ModeSet -and $Mode -ne 'lofi')
      {
        Write-Host 'Error: only one of --history or --lofi can be used.' -ForegroundColor Red
        exit 1
      }
      $Mode = 'lofi'
      $ModeSet = $true
    }
    '^(-d|--download)$'
    {
      $Download = $true
    }
    '^(-p|--path)$'
    {
      $ChoosePath = $true
    }
    '^--help$'
    {
      Show-Usage
      exit 0
    }
    '^--$'
    {
      $EndOfOptions = $true
    }
    default
    {
      if ($arg.StartsWith('-'))
      {
        Write-Host "Error: unknown option: $arg" -ForegroundColor Red
        Write-Host ''
        Show-Usage
        exit 1
      }
      $QueryParts += $arg
    }
  }
}

$Query = $QueryParts -join ' '

if ($ChoosePath -and -not $Download)
{
  Write-Host 'Error: --path requires --download.' -ForegroundColor Red
  exit 1
}

if ($Mode -eq 'lofi' -and $Download)
{
  Write-Host 'Error: --lofi is playback only and cannot be combined with --download.' -ForegroundColor Red
  exit 1
}

# Dependencies are only required for the mode being used.
if ($Download)
{
  $DependencyList = @('fzf', 'yt-dlp', 'ffmpeg')
}
else
{
  $DependencyList = @('fzf', 'mpv', 'yt-dlp')
}

foreach ($app in $DependencyList)
{
  if (-not (Get-Command $app -ErrorAction SilentlyContinue))
  {
    Write-Host "$app not found. Install it first." -ForegroundColor Red
    exit 1
  }
}

Write-Host @'
_         _ _         _          
| |       (_) |       | |         
| |_ _   _ _| |_ _   _| |__   ___ 
| __| | | | | __| | | | '_ \ / _ \
| |_| |_| | | |_| |_| | |_) |  __/
 \__|\__,_|_|\__|\__,_|_.__/ \___| 
'@

# With no query, ask for one now that the banner is on screen.
if ($Mode -eq 'search' -and [string]::IsNullOrWhiteSpace($Query))
{
  $prompt = if ($Download) { 'Search or paste a URL to download' } else { 'Search' }
  $Query = Read-Host -Prompt $prompt

  if ([string]::IsNullOrWhiteSpace($Query))
  {
    Write-Host 'No search query entered, exiting...' -ForegroundColor Red
    exit 1
  }
}

$VideoTitle = $null
$VideoUrl = $null

if ($Mode -eq 'history')
{
  $historySize = 0
  if (Test-Path -LiteralPath $HistoryFile)
  {
    $historySize = (Get-Item -LiteralPath $HistoryFile).Length
  }

  if ($historySize -eq 0)
  {
    Write-Host 'No history yet. Play something with: tuitube <query>'
    exit 1
  }

  $action = if ($Download) { 'download' } else { 'play' }
  $selected = Select-HistoryItem -Filter $Query -Action $action

  if (-not $selected)
  {
    Write-Host 'Not selected, exiting...'
    exit 0
  }

  $parts = $selected -split "`t", 2
  $VideoTitle = $parts[0]
  $VideoUrl = $parts[1]
}
elseif ($Mode -eq 'lofi')
{
  Write-Host 'Fetching Lofi Girl live streams...'

  $results = Search-LofiStreams
  if (-not $results)
  {
    Write-Host 'No live streams found'
    exit 1
  }

  $fzfArgs = @(
    '--delimiter', '|',
    '--with-nth', '2',
    '--preview', 'powershell -NoProfile -Command "Write-Host \"URL: https://youtube.com/watch?v={1}\"; Write-Host \"Title: {2}\"; Write-Host \"Status: live\""',
    '--preview-window', 'bottom',
    '--height', '80%',
    '--layout', 'reverse',
    '--header', 'Select livestream to play (Ctrl-C to cancel)'
  )

  if ($Query)
  {
    $fzfArgs += @('--query', $Query)
  }

  $selected = $results | fzf @fzfArgs

  if (-not $selected)
  {
    Write-Host 'Not selected, exiting...'
    exit 0
  }

  $parts = $selected -split '\|', 2
  $VideoUrl = "https://youtube.com/watch?v=$($parts[0])"
  $VideoTitle = $parts[1]
}
else
{
  # A direct URL only skips search when downloading.
  if ($Download -and $Query -match '^https?://')
  {
    $VideoTitle = $Query
    $VideoUrl = $Query
  }
  else
  {
    Write-Host "Searching for: $Query..."

    $results = Search-YouTube -SearchQuery $Query
    if (-not $results)
    {
      Write-Host 'No results found'
      exit 1
    }

    $action = if ($Download) { 'download' } else { 'play' }
    $selected = $results | fzf `
      --delimiter '|' `
      --with-nth 2 `
      --preview 'powershell -NoProfile -Command "Write-Host \"URL: https://youtube.com/watch?v={1}\"; Write-Host \"Title: {2}\"; Write-Host \"Channel: {3}\"; Write-Host \"Duration: {4}\""' `
      --preview-window 'bottom' `
      --height '80%' `
      --layout reverse `
      --header "Select video to $action (Ctrl-C to cancel)"

    if (-not $selected)
    {
      Write-Host 'Not selected, exiting...'
      exit 0
    }

    $parts = $selected -split '\|'
    $videoId = $parts[0]
    $VideoTitle = $parts[1]
    $VideoUrl = "https://youtube.com/watch?v=$videoId"
  }
}

if ($Download)
{
  $mediaType = Select-MediaType
  if (-not $mediaType)
  {
    Write-Host 'Not selected, exiting...'
    exit 0
  }

  if ($ChoosePath)
  {
    $downloadDir = Select-DownloadDirectory
    if (-not $downloadDir)
    {
      Write-Host 'Not selected, exiting...'
      exit 0
    }
  }
  else
  {
    if ($mediaType -like 'Audio*')
    {
      $downloadDir = $DefaultAudioDir
    }
    else
    {
      $downloadDir = $DefaultVideoDir
    }
  }

  $downloadDir = Resolve-DownloadDirectory -InputPath $downloadDir

  if ($mediaType -like 'Audio*')
  {
    Download-Audio -Url $VideoUrl -Directory $downloadDir
  }
  else
  {
    Download-Video -Url $VideoUrl -Directory $downloadDir
  }

  exit 0
}

# Only played search results are saved to history.
if ($Mode -eq 'search')
{
  if (-not (Test-Path -LiteralPath $HistoryFile))
  {
    New-Item -ItemType File -Path $HistoryFile -Force | Out-Null
  }

  if (-not (Select-String -LiteralPath $HistoryFile -SimpleMatch -Pattern $VideoTitle -Quiet))
  {
    Add-Content -LiteralPath $HistoryFile -Value "$VideoTitle - $VideoUrl"
  }
}

Write-Host "Playing: $VideoTitle"
mpv --window-minimized=yes $VideoUrl
