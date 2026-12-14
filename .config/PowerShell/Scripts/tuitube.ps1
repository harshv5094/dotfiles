#Requires -Version 5.1
# SCRIPT NAME: tuitube
# AUTHOR: Harsh Vyapari (@harshv5094)
# VERSION: v1.0

$HistoryFile = Join-Path $env:USERPROFILE '.tuitube.txt'
$LegacyHistoryFile = Join-Path $env:USERPROFILE '.ytsearch.txt'
$DefaultAudioDir = Join-Path $env:USERPROFILE 'Music'
$DefaultVideoDir = Join-Path $env:USERPROFILE 'Videos'

# Optional config: ~/.config/tuitube/config (key=value lines)
#   impersonate=chrome    # yt-dlp impersonation target (curl_cffi backend)
$ConfigFile = if ($env:XDG_CONFIG_HOME)
{
  Join-Path $env:XDG_CONFIG_HOME 'tuitube\config'
}
else
{
  Join-Path $env:USERPROFILE '.config\tuitube\config'
}

$Impersonate = ''
if (Test-Path -LiteralPath $ConfigFile)
{
  foreach ($line in Get-Content -LiteralPath $ConfigFile)
  {
    if ($line -match '^\s*impersonate\s*=\s*(.*?)\s*$')
    {
      $value = $matches[1] -replace '\s+#.*$', ''
      $Impersonate = $value.Trim().Trim('"').Trim("'")
    }
  }
}

# Env overrides config. Set to 1/true to use the default browser (chrome).
if (-not [string]::IsNullOrWhiteSpace($env:TUITUBE_IMPERSONATE))
{
  $Impersonate = $env:TUITUBE_IMPERSONATE
}
if ($Impersonate -match '^(1|true|yes|on)$')
{
  $Impersonate = 'chrome'
}

# yt-dlp args shared across search, metadata, and downloads.
$YtdlArgs = @()
if ($Impersonate)
{
  $YtdlArgs = @('--impersonate', $Impersonate)
}

# Migrate the old history file once, so existing entries are kept.
if (-not (Test-Path -LiteralPath $HistoryFile) -and (Test-Path -LiteralPath $LegacyHistoryFile))
{
  Move-Item -LiteralPath $LegacyHistoryFile -Destination $HistoryFile -ErrorAction SilentlyContinue
}

function Show-Usage
{
  Write-Host @'
Usage: tuitube [<query|url>]
       tuitube -h|--history [filter]
       tuitube -l|--lofi [filter]
       tuitube -d|--download [<query|url>] [-p|--path]
       tuitube -h|--history -d|--download [filter] [-p|--path]

Search YouTube and play a result in mpv, or download it with yt-dlp.
A URL is played or downloaded directly, without a search.
With no query or URL, tuitube asks for one.

The optional [filter] is passed to fzf as the initial query.

Options:
  -h, --history   Pick from saved history (~/.tuitube.txt)
  -l, --lofi      List Lofi Girl's live streams (playback only)
  -d, --download  Download the selected item instead of playing it
  -p, --path      Choose the download folder with fzf
                  (default: ~/Music for audio, ~/Videos for video)
      --help      Show this help

Downloads:
  You are asked for the format: Audio (mp3) or Video (mp4).
  Audio downloads embed the thumbnail and metadata and remove
  SponsorBlock segments. --path requires --download.

Examples:
  tuitube                         Prompt for a search or URL
  tuitube lofi hip hop radio      Search and play
  tuitube https://youtu.be/...    Play a URL directly
  tuitube --history chill         Pick from history, pre-filtered
  tuitube --lofi                  Play a live Lofi Girl stream
  tuitube --download <query|url>  Download audio or video
  tuitube -d --path <query>       Pick the download folder
  tuitube -h -d                   Download from history

Played videos are saved to ~/.tuitube.txt; --lofi is not saved.
'@
}

# A URL skips the fzf search entirely.
function Test-DirectUrl
{
  param([string]$Text)

  if ($Text -match '^https?://')
  {
    return $true
  }
  if ($Text -match '^(www\.|m\.|music\.)?youtube\.com/')
  {
    return $true
  }
  if ($Text -match '^youtu\.be/')
  {
    return $true
  }
  return $false
}

function Get-DirectUrlTitle
{
  param([string]$Url)

  $title = & yt-dlp @YtdlArgs --get-title --no-warnings --no-playlist $Url 2>$null |
    Select-Object -First 1

  if ([string]::IsNullOrWhiteSpace($title))
  {
    return $Url
  }

  return ([string]$title).Trim()
}

# Function to fetch search results
function Search-YouTube
{
  param([string]$SearchQuery)

  yt-dlp @YtdlArgs "ytsearch6:$SearchQuery" `
    --flat-playlist `
    --print "%(id)s`t%(title)s`t%(channel)s`t%(duration_string)s" `
    --playlist-end 6 `
    --skip-download `
    --quiet
}

# Lofi Girl's live streams tab (UCSJ4gkVC6NrvII8umztf0Ow).
$LofiStreamsUrl = 'https://www.youtube.com/channel/UCSJ4gkVC6NrvII8umztf0Ow/streams'

# Function to fetch the currently live streams
function Search-LofiStreams
{
  yt-dlp @YtdlArgs --flat-playlist `
    --match-filter "live_status = is_live" `
    --print "%(id)s`t%(title)s" `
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

  try
  {
    $dir = [System.IO.Path]::GetFullPath($dir).TrimEnd([char[]]@('\', '/'))
  }
  catch
  {
    Write-Host "Error: invalid download directory: $InputPath" -ForegroundColor Red
    return $null
  }

  if (-not (Test-Path -LiteralPath $dir -PathType Container))
  {
    try
    {
      New-Item -ItemType Directory -Path $dir -Force -ErrorAction Stop | Out-Null
    }
    catch
    {
      # Verified below; New-Item can also fail without throwing.
    }

    if (-not (Test-Path -LiteralPath $dir -PathType Container))
    {
      Write-Host "Error: could not create download directory: $dir" -ForegroundColor Red
      return $null
    }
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

  yt-dlp @YtdlArgs -x `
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

  yt-dlp @YtdlArgs -f "bv*+ba/b" `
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
 _____     _ _         _          
|_   _|   (_) |       | |         
  | |_   _ _| |_ _   _| |__   ___ 
  | | | | | | __| | | | '_ \ / _ \
  | | |_| | | |_| |_| | |_) |  __/
  \_/\__,_|_|\__|\__,_|_.__/ \___|
'@

# With no query or URL, ask for one now that the banner is on screen.
if ($Mode -eq 'search' -and [string]::IsNullOrWhiteSpace($Query))
{
  $Query = Read-Host -Prompt 'Search or URL'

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

  Write-Host 'Opening history file...'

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
    '--delimiter', '\t',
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

  $parts = $selected -split "`t", 2
  $VideoUrl = "https://youtube.com/watch?v=$($parts[0])"
  $VideoTitle = $parts[1]
}
else
{
  # A direct URL skips search for playback as well as download.
  if (Test-DirectUrl $Query)
  {
    $VideoUrl = $Query
    if ($VideoUrl -notmatch '^https?://')
    {
      $VideoUrl = "https://$VideoUrl"
    }
    $VideoTitle = Get-DirectUrlTitle -Url $VideoUrl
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
      --delimiter "\t" `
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

    $parts = $selected -split "`t"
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

  $resolvedDir = Resolve-DownloadDirectory -InputPath $downloadDir
  if (-not $resolvedDir)
  {
    exit 1
  }
  $downloadDir = $resolvedDir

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

$mpvArgs = @('--window-minimized=yes')
if ($Impersonate)
{
  $mpvArgs += "--ytdl-raw-options=impersonate=$Impersonate"
}

Write-Host "Playing: $VideoTitle"
mpv @mpvArgs $VideoUrl
