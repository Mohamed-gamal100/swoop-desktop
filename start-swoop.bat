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
if defined EXE goto :before_launch
if exist "%RT%\electron.exe" set "EXE=%RT%\electron.exe"
if defined EXE goto :before_launch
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
"%PS%" -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; (New-Object Net.WebClient).DownloadFile('https://raw.githubusercontent.com/Mohamed-gamal100/swoop-desktop/main/swoop-runtime.ps1', $env:TEMP + '\swoop-runtime.ps1'); exit 0 } catch { Write-Output ('ERROR: ' + $_.Exception.Message); exit 1 }"
if errorlevel 1 goto :no_internet
if not exist "%HELPER%" goto :no_internet

:run_ps
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%HELPER%" -AppRoot "%~dp0."
if not "%ERRORLEVEL%"=="0" goto :setup_failed

set "EXE="
if exist "%~dp0node_modules\electron\dist\electron.exe" set "EXE=%~dp0node_modules\electron\dist\electron.exe"
if defined EXE goto :before_launch
if exist "%RT%\electron.exe" set "EXE=%RT%\electron.exe"
if defined EXE goto :before_launch
goto :setup_failed

:before_launch
rem Swoop allows one window at a time. If a copy is still running, the app brings
rem that window forward instead of opening a second one, so say so out loud.
set "PIDFILE=%TEMP%\swoop.pid"
if not exist "%PIDFILE%" goto :launch
set "RUNPID="
set /p RUNPID=<"%PIDFILE%"
if not defined RUNPID goto :launch
tasklist /fi "PID eq %RUNPID%" 2>nul | find /i "electron.exe" >nul
if errorlevel 1 goto :launch
echo   Swoop is already running (process %RUNPID%): bringing its window forward.
echo   If you cannot see a Swoop window, open Task Manager (Ctrl+Shift+Esc),
echo   end the "electron" task, then double-click this file again.

:launch
echo.
echo   Starting Swoop...
start "" "%EXE%" "%~dp0." > "%TEMP%\swoop-launch.log" 2>&1
timeout /t 5 /nobreak >nul
tasklist /fi "imagename eq electron.exe" 2>nul | find /i "electron.exe" >nul
if not errorlevel 1 exit /b 0

echo.
echo   Swoop started and closed again straight away.
echo   What it wrote before closing is below; a photo of this window is enough.
echo.
if exist "%~dp0swoop-startup.log" type "%~dp0swoop-startup.log"
if exist "%TEMP%\swoop-startup.log" type "%TEMP%\swoop-startup.log"
if exist "%TEMP%\swoop-launch.log" type "%TEMP%\swoop-launch.log"
echo.
echo   Send this window to Jimmy.
echo.
pause
exit /b 1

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
echo   Double-click this file once more; if it fails the same way,
echo   send a photo of this window to Jimmy.
echo.
pause
exit /b 1
