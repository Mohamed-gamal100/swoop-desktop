@echo off
rem One double-click update: pulls the newest Swoop from the public repo over
rem this folder and starts it. The Electron engine and ~/.swoop settings are
rem left alone, and this file is not overwritten while it is running.
setlocal EnableExtensions
cd /d "%~dp0"
title Swoop - update
echo.
echo   Swoop - getting the newest version
echo   =================================
echo.
echo   This downloads the current Swoop from GitHub (about 300 KB) and copies it
echo   over this folder. Your engine and your settings stay exactly as they are.
echo.

set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PS%" set "PS=powershell.exe"

set "ZIP=%TEMP%\swoop-update.zip"
set "DIR=%TEMP%\swoop-update"
set "URL=https://github.com/Mohamed-gamal100/swoop-desktop/raw/main/swoop-desktop-latest.zip"

"%PS%" -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; try { [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -Uri '%URL%' -OutFile '%ZIP%' -UseBasicParsing; exit 0 } catch { Write-Host ('   Could not download: ' + $_.Exception.Message); exit 1 }"
if errorlevel 1 goto :failed

if exist "%DIR%" rmdir /s /q "%DIR%"
"%PS%" -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { Expand-Archive -LiteralPath '%ZIP%' -DestinationPath '%DIR%' -Force; exit 0 } catch { Write-Host ('   Could not unpack: ' + $_.Exception.Message); exit 1 }"
if errorlevel 1 goto :failed

echo   Copying the new files over this folder...
robocopy "%DIR%" "%~dp0" /E /XF update-swoop.bat /R:2 /W:1 /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 goto :failed

del "%ZIP%" >nul 2>nul
rmdir /s /q "%DIR%" >nul 2>nul

echo   Updated.
echo.
echo   Starting Swoop...
call "%~dp0start-swoop.bat"
exit /b 0

:failed
echo.
echo   The update did not finish, so nothing was changed. Try it once more; if
echo   it fails the same way, send a photo of this window to Jimmy.
echo.
pause
exit /b 1
