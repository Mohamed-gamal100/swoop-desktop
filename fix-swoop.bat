@echo off
setlocal EnableExtensions
cd /d "%~dp0"
title Swoop
echo.
echo   Swoop
echo   =====
echo.

if "%LOCALAPPDATA%"=="" goto :no_local
set "RT=%LOCALAPPDATA%\Swoop\electron"
goto :check

:no_local
set "RT=%USERPROFILE%\Swoop\electron"

:check
set "EXE="
if exist "%~dp0node_modules\electron\dist\electron.exe" set "EXE=%~dp0node_modules\electron\dist\electron.exe"
if defined EXE goto :launch
if exist "%RT%\electron.exe" set "EXE=%RT%\electron.exe"
if defined EXE goto :launch
goto :setup

:setup
echo   First run: Swoop needs its engine (about 130 MB, needs internet).
echo   It downloads once into your own user folder and stays there.
echo   Nothing else on the PC is touched, and no admin rights are needed.
echo   No npm, no Node.js, nothing for you to type.
echo   Leave this window open; it takes a few minutes.
echo.

set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PS%" set "PS=powershell.exe"

set "HELPER="
if exist "%~dp0swoop-runtime.ps1" set "HELPER=%~dp0swoop-runtime.ps1"
if not defined HELPER if exist "%~dp0scripts\swoop-runtime.ps1" set "HELPER=%~dp0scripts\swoop-runtime.ps1"
if defined HELPER goto :run_ps

echo   The installer file is not in this folder, so I will download it first.
set "HELPER=%TEMP%\swoop-runtime.ps1"
"%PS%" -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; (New-Object Net.WebClient).DownloadFile('https://raw.githubusercontent.com/Mohamed-gamal100/swoop-desktop/main/swoop-runtime.ps1', $env:TEMP + '\swoop-runtime.ps1'); exit 0 } catch { exit 1 }"
if errorlevel 1 goto :no_internet
if not exist "%HELPER%" goto :no_internet

:run_ps
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%HELPER%" -AppRoot "%~dp0."
if not "%ERRORLEVEL%"=="0" goto :setup_failed

set "EXE="
if exist "%~dp0node_modules\electron\dist\electron.exe" set "EXE=%~dp0node_modules\electron\dist\electron.exe"
if defined EXE goto :launch
if exist "%RT%\electron.exe" set "EXE=%RT%\electron.exe"
if defined EXE goto :launch
goto :setup_failed

:launch
echo.
echo   Starting Swoop...
start "" "%EXE%" "%~dp0."
exit /b 0

:no_internet
echo.
echo   Swoop could not reach the internet to download its engine.
echo   Check the connection, then double-click start-swoop.bat again.
echo.
pause
exit /b 1

:setup_failed
echo.
echo   The engine download did not finish, so Swoop cannot start yet.
echo   Double-click start-swoop.bat once more; if it fails the same way,
echo   send a photo of this window to Jimmy.
echo.
pause
exit /b 1
