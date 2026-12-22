<#
  Swoop - one-click Arabic voice setup for Windows.

  What this does, in order:
    1. downloads the whisper.cpp Windows program (whisper-cli.exe + its DLLs)
    2. downloads a speech model that understands Arabic
    3. puts both under  %USERPROFILE%\.swoop\whisper
    4. writes %USERPROFILE%\.swoop\config.json with the two paths Swoop reads
    5. runs the program to prove it works, and prints the version it found

  It needs internet once, asks for no admin rights, and writes nothing outside
  %USERPROFILE%\.swoop and %TEMP%.

  Usage:  setup-arabic-voice.bat            -> small model (best Arabic, ~465 MB)
          setup-arabic-voice.bat base       -> base model (faster, smaller, ~141 MB)
          setup-arabic-voice.bat small-q5_1 -> small quantised (~181 MB)

  Swoop reads src/speech.js:  config.whisperBin  and  config.whisperModel,
  and runs:  whisper-cli.exe -m <model> -f <wav> -nt -l auto --no-prints
  Those flags exist in whisper.cpp v1.9.2 (checked in examples/cli/cli.cpp).
#>

[CmdletBinding()]
param(
  [ValidateSet('small', 'base', 'small-q5_1')]
  [string]$Model = 'small',
  [switch]$Force
)

$ErrorActionPreference = 'Stop'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
$ProgressPreference = 'SilentlyContinue'

# ---------------------------------------------------------------- what we install
# whisper.cpp tag with Windows binaries: v1.9.2 is the newest tagged release that
# actually ships whisper-bin-x64.zip (v1.9.6 / v1.9.5 / v1.9.4 tags have no files
# attached, only the CI build tags do). Sizes are the real ones, used to catch a
# truncated download or a proxy error page saved as a file.
$ReleaseTag  = 'v1.9.2'
$BinUrl      = "https://github.com/ggml-org/whisper.cpp/releases/download/$ReleaseTag/whisper-bin-x64.zip"
$BinBytes    = 8194445
$ModelUrlBase = 'https://huggingface.co/ggerganov/whisper.cpp/resolve/main/'

$Models = @{
  'small'      = @{ File = 'ggml-small.bin';     Bytes = 487601967; Note = 'best for Arabic, about 465 MB to download' }
  'base'       = @{ File = 'ggml-base.bin';      Bytes = 147951465; Note = 'faster and smaller, a little less accurate, about 141 MB' }
  'small-q5_1' = @{ File = 'ggml-small-q5_1.bin'; Bytes = 190085487; Note = 'small with lighter weights, about 181 MB' }
}
$Pick = $Models[$Model]

# ---------------------------------------------------------------- paths
$Home2   = $env:USERPROFILE
$SwoopDir = Join-Path $Home2 '.swoop'
$WhisperDir = Join-Path $SwoopDir 'whisper'
$BinDir  = Join-Path $WhisperDir 'bin'
$ModelsDir = Join-Path $WhisperDir 'models'
$ExePath = Join-Path $BinDir 'whisper-cli.exe'
$ModelPath = Join-Path $ModelsDir $Pick.File
$ConfigPath = Join-Path $SwoopDir 'config.json'

# ---------------------------------------------------------------- talking to the user
function Say($m)  { Write-Host ''; Write-Host $m }
function Step($m) { Write-Host ''; Write-Host ('== ' + $m) -ForegroundColor Cyan }
function Ok($m)   { Write-Host ('   OK   ' + $m) -ForegroundColor Green }
function Note($m) { Write-Host ('        ' + $m) }
function Warn($m) { Write-Host ('   WARN ' + $m) -ForegroundColor Yellow }
function Bad($m)  { Write-Host ('   FAIL ' + $m) -ForegroundColor Red }

function Get-FileWithProgress {
  param([string]$Url, [string]$Dest, [int64]$Expected, [string]$Label)

  $req = [System.Net.WebRequest]::Create($Url)
  $req.Timeout = 60000
  $req.ReadWriteTimeout = 120000
  $req.UserAgent = 'SwoopSetup/1.0'
  $resp = $req.GetResponse()
  try {
    $total = [int64]$resp.ContentLength
    if ($total -le 0) { $total = $Expected }
    $in = $resp.GetResponseStream()
    $out = [System.IO.File]::Create($Dest)
    try {
      $buf = New-Object byte[] 262144
      $done = [int64]0
      $nextReport = [int64]0
      while (($read = $in.Read($buf, 0, $buf.Length)) -gt 0) {
        $out.Write($buf, 0, $read)
        $done += $read
        if ($done -ge $nextReport) {
          $pct = [int](100 * $done / $total)
          if ($pct -gt 100) { $pct = 100 }
          Write-Host ('        {0}: {1}%  ({2} MB of {3} MB)' -f $Label, $pct, [int]($done / 1MB), [int]($total / 1MB))
          $nextReport = $done + [int64]($total / 10)
        }
      }
    } finally {
      $out.Close()
      $in.Close()
    }
  } finally {
    $resp.Close()
  }

  $got = (Get-Item -LiteralPath $Dest).Length
  if ($Expected -gt 0 -and $got -ne $Expected) {
    throw ("the download is the wrong size ({0} bytes instead of {1}). That usually means the connection dropped or a proxy/antivirus page was saved instead of the file. Run the setup again." -f $got, $Expected)
  }
}

function Test-Exe($exe) {
  # Runs the program and returns what it printed. Returns $null on success.
  $out = ''
  $code = 0
  try {
    $out = (& $exe --version 2>&1 | Out-String).Trim()
    $code = $LASTEXITCODE
  } catch {
    return $_.Exception.Message
  }
  if ($code -eq 0 -and $out -match 'whisper.cpp version') { return $null }
  if ($code -ne 0) {
    if ($code -eq -1073741515 -or $code -eq 3221225781) {
      return 'Windows could not start whisper-cli.exe because the Microsoft Visual C++ runtime is missing (error 0xC0000135).'
    }
    if ($code -eq -1073741701 -or $code -eq 3221225595) {
      return 'Windows refused to run whisper-cli.exe (error 0xC000007B): the file is damaged or built for a different kind of PC. Run this setup again.'
    }
    if ($out -match 'Access is denied') {
      return ('Windows would not start whisper-cli.exe (code ' + $code + '): an antivirus or a permission rule is blocking it. It said: ' + $out)
    }
    return ("whisper-cli.exe stopped with code {0}. It printed: {1}" -f $code, $out)
  }
  return ('whisper-cli.exe ran but did not report a version. It printed: ' + $out)
}

function New-SilenceWav {
  param([string]$Path, [int]$Seconds)
  $rate = 16000
  $ch = 1
  $bits = 16
  $dataLen = $rate * $Seconds * $ch * ($bits / 8)
  $fs = [System.IO.File]::Create($Path)
  $bw = New-Object System.IO.BinaryWriter($fs)
  try {
    $ascii = [System.Text.Encoding]::ASCII
    $bw.Write($ascii.GetBytes('RIFF'))
    $bw.Write([int](36 + $dataLen))
    $bw.Write($ascii.GetBytes('WAVEfmt '))
    $bw.Write([int]16)
    $bw.Write([int16]1)
    $bw.Write([int16]$ch)
    $bw.Write([int]$rate)
    $bw.Write([int]($rate * $ch * $bits / 8))
    $bw.Write([int16]($ch * $bits / 8))
    $bw.Write([int16]$bits)
    $bw.Write($ascii.GetBytes('data'))
    $bw.Write([int]$dataLen)
    $bw.Write((New-Object byte[] $dataLen))
  } finally {
    $bw.Close()
    $fs.Close()
  }
}

# ---------------------------------------------------------------- go
$exitCode = 0
$tmpZip = Join-Path $env:TEMP 'swoop-whisper-bin.zip'
$tmpDir = Join-Path $env:TEMP ('swoop-whisper-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
$tmpWav = Join-Path $env:TEMP 'swoop-setup-silence.wav'

Write-Host ''
Write-Host '  Swoop - Arabic voice setup (whisper.cpp)' -ForegroundColor White
Write-Host '  ========================================' -ForegroundColor White
Note ('Model: ' + $Model + ' - ' + $Pick.Note)
Note ('Installing into: ' + $WhisperDir)

try {
  # ------------------------------------------------------------ 0. preconditions
  Step 'Checking this machine'
  if (-not $Home2) { throw 'I could not find your user folder (USERPROFILE is empty).' }
  if (-not (Test-Path -LiteralPath $Home2)) { throw ('Your user folder does not exist: ' + $Home2) }
  Note ('User folder: ' + $Home2)
  Note ('Windows: ' + [System.Environment]::OSVersion.VersionString + ', ' + $env:PROCESSOR_ARCHITECTURE)
  if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') {
    Note 'ARM64 Windows: the 64-bit x64 build runs under emulation here. It works, just slower.'
  }
  $sysRoot = $env:SystemRoot
  if (-not $sysRoot) { $sysRoot = $env:windir }
  if ($sysRoot) {
    $missing = @()
    foreach ($dll in @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')) {
      if (-not (Test-Path -LiteralPath (Join-Path $sysRoot ('System32\' + $dll)))) { $missing += $dll }
    }
    if ($missing.Count -gt 0) {
      Warn ('The Microsoft Visual C++ runtime looks incomplete: ' + ($missing -join ', ') + ' not found.')
      Note 'If the next step says the program cannot start, install it from https://aka.ms/vs/17/release/vc_redist.x64.exe (free, from Microsoft), then run this setup again.'
    }
  }

  $root = [System.IO.Path]::GetPathRoot($Home2)
  $needBytes = [int64]($Pick.Bytes + 250MB)
  try {
    $drive = New-Object System.IO.DriveInfo($root)
    $free = $drive.AvailableFreeSpace
    Note ('Free space on ' + $root + ': ' + [int]($free / 1MB) + ' MB')
    if ($free -lt $needBytes) {
      throw ('Not enough free space on ' + $root + '. This needs about ' + [int]($needBytes / 1MB) + ' MB free.')
    }
  } catch [System.ArgumentException] {
    Warn 'Could not read the free space on this drive; carrying on.'
  }

  New-Item -ItemType Directory -Force -Path $BinDir | Out-Null
  New-Item -ItemType Directory -Force -Path $ModelsDir | Out-Null
  New-Item -ItemType Directory -Force -Path $SwoopDir | Out-Null
  Ok 'Folders are ready.'

  # ------------------------------------------------------------ 1. whisper.cpp program
  Step 'Installing the whisper.cpp program'
  if ((Test-Path -LiteralPath $ExePath) -and (-not $Force)) {
    Ok ('Already installed: ' + $ExePath)
  } else {
    Note ('Downloading whisper.cpp ' + $ReleaseTag + ' for 64-bit Windows (about 8 MB)...')
    Get-FileWithProgress -Url $BinUrl -Dest $tmpZip -Expected $BinBytes -Label 'whisper.cpp'
    Ok 'Downloaded.'

    Note 'Unpacking...'
    try { Add-Type -AssemblyName System.IO.Compression.FileSystem } catch { }
    New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null
    [System.IO.Compression.ZipFile]::ExtractToDirectory($tmpZip, $tmpDir)
    $found = Get-ChildItem -LiteralPath $tmpDir -Recurse -Filter 'whisper-cli.exe' | Select-Object -First 1
    if (-not $found) { throw 'The whisper.cpp download did not contain whisper-cli.exe. The release layout may have changed.' }
    $fromDir = $found.Directory.FullName
    Copy-Item -Path (Join-Path $fromDir '*') -Destination $BinDir -Recurse -Force
    try { Get-ChildItem -LiteralPath $BinDir -File | Unblock-File -ErrorAction SilentlyContinue } catch { }
    Ok ('Program files copied to ' + $BinDir)
  }

  if (-not (Test-Path -LiteralPath $ExePath)) { throw ('whisper-cli.exe is missing after unpacking: ' + $ExePath) }

  # ------------------------------------------------------------ 2. does the program run
  # Check the program before pulling 465 MB of model: the Windows build needs the
  # Microsoft Visual C++ runtime, which most machines have and some do not.
  Step 'Checking that the program runs'
  $problem = Test-Exe $ExePath
  if ($problem) { throw $problem }
  $ver = (& $ExePath --version 2>&1 | Out-String).Trim()
  Ok $ver

  # ------------------------------------------------------------ 3. model
  Step 'Installing the speech model'
  $haveModel = $false
  if ((Test-Path -LiteralPath $ModelPath) -and (-not $Force)) {
    $size = (Get-Item -LiteralPath $ModelPath).Length
    if ($size -eq $Pick.Bytes) {
      Ok ('Already installed: ' + $ModelPath)
      $haveModel = $true
    } else {
      Warn ('An unfinished model file was there (' + $size + ' bytes); downloading it again.')
      Remove-Item -LiteralPath $ModelPath -Force
    }
  }
  if (-not $haveModel) {
    Note ('Downloading ' + $Pick.File + ' (' + [int]($Pick.Bytes / 1MB) + ' MB). This is the long part: 2-10 minutes on a normal connection.')
    Get-FileWithProgress -Url ($ModelUrlBase + $Pick.File) -Dest $ModelPath -Expected $Pick.Bytes -Label 'model'
    Ok ('Model saved to ' + $ModelPath)
  }

  # ------------------------------------------------------------ 4. config.json
  Step 'Pointing Swoop at it'
  $cfg = @{}
  if (Test-Path -LiteralPath $ConfigPath) {
    $backup = $ConfigPath + '.bak'
    try {
      $raw = Get-Content -LiteralPath $ConfigPath -Raw
      if ($raw -and $raw.Trim()) {
        $existing = $raw | ConvertFrom-Json
        foreach ($p in $existing.PSObject.Properties) { $cfg[$p.Name] = $p.Value }
        Copy-Item -LiteralPath $ConfigPath -Destination $backup -Force
        Note ('Kept your other settings, backed up the old file to ' + $backup)
      }
    } catch {
      $broken = $ConfigPath + '.broken'
      Copy-Item -LiteralPath $ConfigPath -Destination $broken -Force
      Warn ('Your old config.json could not be read; it is saved as ' + $broken)
      $cfg = @{}
    }
  }

  $cfg['whisperBin'] = ($ExePath -replace '\\', '/')
  $cfg['whisperModel'] = ($ModelPath -replace '\\', '/')
  $json = $cfg | ConvertTo-Json -Depth 6
  $utf8 = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($ConfigPath, $json + [Environment]::NewLine, $utf8)

  $check = (Get-Content -LiteralPath $ConfigPath -Raw) | ConvertFrom-Json
  if ($check.whisperBin -ne $cfg['whisperBin'] -or $check.whisperModel -ne $cfg['whisperModel']) {
    throw ('config.json was written but does not read back correctly: ' + $ConfigPath)
  }
  Ok ('Wrote ' + $ConfigPath)
  Note ('whisperBin   = ' + $check.whisperBin)
  Note ('whisperModel = ' + $check.whisperModel)

  # ------------------------------------------------------------ 5. end to end
  Step 'One last check: transcribing a test sound with the model'
  New-SilenceWav -Path $tmpWav -Seconds 2
  $so = Join-Path $env:TEMP 'swoop-setup-out.txt'
  $se = Join-Path $env:TEMP 'swoop-setup-err.txt'
  $argLine = '-m "{0}" -f "{1}" -nt --no-prints -l auto' -f $ModelPath, $tmpWav
  $proc = Start-Process -FilePath $ExePath -ArgumentList $argLine -NoNewWindow -PassThru -RedirectStandardOutput $so -RedirectStandardError $se
  if (-not $proc.WaitForExit(300000)) {
    try { $proc.Kill() } catch { }
    throw 'The test transcription did not finish in 5 minutes, so this machine is too slow for this model. Run the setup again with:  setup-arabic-voice.bat base'
  }
  if ($proc.ExitCode -ne 0) {
    $errText = ''
    if (Test-Path -LiteralPath $se) { $errText = (Get-Content -LiteralPath $se -Raw) }
    throw ('The test transcription failed (code ' + $proc.ExitCode + '). It said: ' + $errText.Trim())
  }
  Ok 'The model loaded and transcribed. Arabic voice is ready.'

  # ------------------------------------------------------------ done
  Write-Host ''
  Write-Host '  ========================================' -ForegroundColor Green
  Write-Host '  DONE. Arabic voice is set up.' -ForegroundColor Green
  Write-Host '  ========================================' -ForegroundColor Green
  Say 'Next: close Swoop if it is open, then start it again with run-windows.bat.'
  Say 'In the Swoop log, the first lines should say:'
  Say ('   Microphone: whisper.cpp - whisper.cpp: ' + $cfg['whisperBin'])
  Say 'Hold Ctrl+Alt+Space, say your command in Arabic, and let go.'
  Say ('If you ever want to remove it: delete the folder ' + $WhisperDir + ' and the whisperBin/whisperModel lines in ' + $ConfigPath + '.')
} catch {
  $exitCode = 1
  Write-Host ''
  Bad $_.Exception.Message
  Write-Host ''
  Write-Host '  What to do now:' -ForegroundColor Yellow
  if ($_.Exception.Message -match 'Visual C|C0000135') {
    Write-Host '   1. Install the free Microsoft Visual C++ Redistributable (x64) from Microsoft:'
    Write-Host '        https://aka.ms/vs/17/release/vc_redist.x64.exe'
    Write-Host '   2. Then double-click setup-arabic-voice.bat again. The big model is not downloaded twice.'
  } else {
    Write-Host '   1. Check the internet connection, then double-click setup-arabic-voice.bat again.'
    Write-Host '   2. A VPN, proxy or antivirus can block the download; turn it off for a few minutes and retry.'
    Write-Host '   3. If it keeps failing, send a photo of this window to Jimmy and he will sort it out.'
  }
  Write-Host ('   Nothing was changed outside ' + $SwoopDir)
} finally {
  foreach ($p in @($tmpZip, $tmpWav, (Join-Path $env:TEMP 'swoop-setup-out.txt'), (Join-Path $env:TEMP 'swoop-setup-err.txt'))) {
    try { if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force } } catch { }
  }
  try { if (Test-Path -LiteralPath $tmpDir) { Remove-Item -LiteralPath $tmpDir -Recurse -Force } } catch { }
}

exit $exitCode
