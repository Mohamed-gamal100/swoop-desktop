@echo off
setlocal
cd /d "%~dp0"
title Swoop - Arabic voice setup
echo.
echo   Swoop - Arabic voice setup (whisper.cpp)
echo   ========================================
echo.
echo   This downloads the Arabic speech engine and a speech model into your
echo   own user folder. It needs internet once and takes a few minutes.
echo   No admin rights, nothing else on the PC is touched.
echo.

set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PS%" set "PS=powershell.exe"

set "HELPER="
if exist "%~dp0setup-arabic-voice.ps1" set "HELPER=%~dp0setup-arabic-voice.ps1"
if not defined HELPER if exist "%~dp0scripts\setup-arabic-voice.ps1" set "HELPER=%~dp0scripts\setup-arabic-voice.ps1"
if defined HELPER goto :run

echo   The helper script is not next to this file, so I will download it first.
set "HELPER=%TEMP%\swoop-setup-arabic-voice.ps1"
"%PS%" -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; (New-Object Net.WebClient).DownloadFile('https://raw.githubusercontent.com/Mohamed-gamal100/swoop-desktop/main/setup-arabic-voice.ps1', $env:TEMP + '\swoop-setup-arabic-voice.ps1'); exit 0 } catch { Write-Host ('   Could not download the setup script: ' + $_.Exception.Message); exit 1 }"
if errorlevel 1 goto :failed
if not exist "%HELPER%" goto :failed

:run
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%HELPER%" %*
set "RC=%ERRORLEVEL%"
echo.
if "%RC%"=="0" goto :done
goto :failed

:done
echo   Setup finished. You can close this window.
echo   Start Swoop again with run-windows.bat to use the Arabic microphone.
echo.
pause
exit /b 0

:failed
echo.
echo   Setup did not finish. The reason is in the lines above this one.
echo   Try once more; if it fails the same way, send a photo of this window to Jimmy.
echo.
pause
exit /b 1
