# Swoop engine installer.
#
# Downloads the Electron engine Swoop runs on, unpacks it where the app expects
# it, and checks the program file is really there. It never calls npm and never
# calls Electron's own install.js: on current npm versions that script is
# blocked (or exits without downloading), which is why "Electron failed to
# install correctly" happened in the first place.
#
# Where it puts the engine:
#   * node_modules\electron\dist  - when the folder has node_modules\electron
#     (this is also what makes "npm start" work afterwards), plus path.txt.
#   * %LOCALAPPDATA%\Swoop\electron - when there is no node_modules at all,
#     so a fresh unzip needs no npm and no Node.js.
#
# No admin rights, nothing installed system-wide.

param(
  [string]$Version  = '',
  [string]$Platform = 'win32-x64',
  [string]$ExeName  = 'electron.exe',
  [string]$AppRoot  = '',
  [string]$Dest     = '',
  [string]$WorkDir  = '',
  [switch]$Force
)

$ErrorActionPreference = 'Stop'
$ProgressPreference    = 'SilentlyContinue'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }

if ([string]::IsNullOrWhiteSpace($AppRoot)) { $AppRoot = (Get-Location).Path }

$writePathTxt = $false
$pkgJson = Join-Path $AppRoot 'node_modules/electron/package.json'
if ([string]::IsNullOrWhiteSpace($Dest)) {
  if (Test-Path -LiteralPath $pkgJson) {
    $Dest = Join-Path $AppRoot 'node_modules/electron/dist'
    $writePathTxt = $true
  } else {
    if ([string]::IsNullOrWhiteSpace($env:LOCALAPPDATA)) {
      $base = Join-Path $env:USERPROFILE 'AppData/Local'
    } else {
      $base = $env:LOCALAPPDATA
    }
    $Dest = Join-Path $base 'Swoop\electron'
  }
}

# Use the Electron version the folder actually pinned, so the download matches.
if ([string]::IsNullOrWhiteSpace($Version)) {
  $Version = '38.8.6'
  if (Test-Path -LiteralPath $pkgJson) {
    try {
      $pkg = Get-Content -LiteralPath $pkgJson -Raw | ConvertFrom-Json
      $found = [string]$pkg.version
      if ($found -match '^\d+\.\d+\.\d+') { $Version = $matches[0] }
    } catch {
      Write-Host '   Could not read the pinned Electron version; using the default.'
    }
  }
}

if ([string]::IsNullOrWhiteSpace($WorkDir)) { $WorkDir = $env:TEMP }
if ([string]::IsNullOrWhiteSpace($WorkDir)) { $WorkDir = $Dest }

$exe = Join-Path $Dest $ExeName

function Test-Engine {
  param([string]$path)
  if (-not (Test-Path -LiteralPath $path)) { return $false }
  try {
    return ((Get-Item -LiteralPath $path).Length -gt 1000000)
  } catch {
    return $false
  }
}

if ((Test-Engine $exe) -and (-not $Force)) {
  Write-Host ('   Engine already installed: ' + $exe)
  exit 0
}

if ($Force -and (Test-Path -LiteralPath $Dest)) {
  Write-Host '   Removing the old copy of the engine ...'
  Remove-Item -LiteralPath $Dest -Recurse -Force -ErrorAction SilentlyContinue
}

$file = "electron-v$Version-$Platform.zip"
$urls = @(
  "https://github.com/electron/electron/releases/download/v$Version/$file",
  "https://npmmirror.com/mirrors/electron/$Version/$file"
)

Write-Host ('   Engine version ' + $Version + ' for ' + $Platform + '.')
New-Item -ItemType Directory -Force -Path $Dest | Out-Null
$tmp = Join-Path $WorkDir 'swoop-electron.zip'
if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }

$got = $false
foreach ($u in $urls) {
  $host_ = $u
  try { $host_ = ([Uri]$u).Host } catch { }
  Write-Host ('   Downloading the Swoop engine (about 130 MB) from ' + $host_ + ' ...')
  try {
    Invoke-WebRequest -Uri $u -OutFile $tmp -UseBasicParsing -TimeoutSec 1800
    $size = 0
    if (Test-Path -LiteralPath $tmp) { $size = (Get-Item -LiteralPath $tmp).Length }
    if ($size -gt 50000000) {
      Write-Host ('   Downloaded ' + [math]::Round($size / 1048576) + ' MB.')
      $got = $true
      break
    }
    Write-Host '   That download came through incomplete; trying another server.'
  } catch {
    Write-Host ('   That server did not work: ' + $_.Exception.Message)
  }
}

if (-not $got) {
  Write-Host '   Could not download the engine.'
  exit 2
}

Write-Host '   Unpacking. This takes a minute or two on some laptops ...'
try {
  Expand-Archive -LiteralPath $tmp -DestinationPath $Dest -Force
} catch {
  Write-Host ('   Could not unpack the download: ' + $_.Exception.Message)
  exit 3
}
Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue

if (-not (Test-Engine $exe)) {
  Write-Host '   The unpacked engine is missing its program file.'
  exit 3
}

if ($writePathTxt) {
  try {
    Set-Content -LiteralPath (Join-Path $AppRoot 'node_modules/electron/path.txt') -Value $ExeName -Encoding ASCII -NoNewline
  } catch {
    Write-Host ('   Could not write path.txt: ' + $_.Exception.Message)
  }
}

Write-Host ('   Engine ready: ' + $exe)
exit 0
