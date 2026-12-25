@echo off
rem One double-click update: pulls the newest Swoop from the public repo and
rem puts it over this folder. If this folder cannot be written (C:\swoop often
rem needs administrator rights), it installs into %LOCALAPPDATA%\Swoop\app
rem instead, which never needs elevation, and starts that copy.
rem Every step says which part failed and why, so a photo of this window is
rem enough to know the cause.
setlocal EnableExtensions
cd /d "%~dp0"
title Swoop - update
echo.
echo   Swoop - getting the newest version
echo   =================================
echo.

set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PS%" set "PS=powershell.exe"

set "ZIP=%TEMP%\swoop-update.zip"
set "DIR=%TEMP%\swoop-update"
set "LOG=%TEMP%\swoop-update-log.txt"
set "URL=https://github.com/Mohamed-gamal100/swoop-desktop/raw/main/swoop-desktop-latest.zip"
set "APPDIR=%~dp0"
set "APPDIR=%APPDIR:~0,-1%"
set "TARGET="
set "USEDFALLBACK="

if exist "%LOG%" del "%LOG%" >nul 2>nul

echo   [1 of 3] Downloading Swoop from github.com (about 300 KB) ...
"%PS%" -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; try { [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -Uri '%URL%' -OutFile '%ZIP%' -UseBasicParsing; exit 0 } catch { Write-Output ('ERROR: ' + $_.Exception.Message); exit 1 }" >> "%LOG%" 2>&1
if errorlevel 1 goto :fail_download
if not exist "%ZIP%" goto :fail_download
echo         ok

echo   [2 of 3] Unpacking ...
if exist "%DIR%" rmdir /s /q "%DIR%" >nul 2>nul
"%PS%" -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { Expand-Archive -LiteralPath '%ZIP%' -DestinationPath '%DIR%' -Force; exit 0 } catch { Write-Output ('ERROR: ' + $_.Exception.Message); exit 1 }" >> "%LOG%" 2>&1
if errorlevel 1 goto :fail_unzip
if not exist "%DIR%\main.js" goto :fail_unzip
echo         ok

echo   [3 of 3] Copying the new files into "%APPDIR%" ...
copy /y nul "%APPDIR%\.swoop-write-test" >nul 2>&1
if errorlevel 1 goto :no_write_access
del "%APPDIR%\.swoop-write-test" >nul 2>nul
set "TARGET=%APPDIR%"
robocopy "%DIR%" "%TARGET%" /E /XF update-swoop.bat /R:1 /W:1 /NFL /NDL /NJH /NJS /NP /LOG+:"%LOG%" >nul 2>&1
set "RC=%ERRORLEVEL%"
if errorlevel 8 goto :copy_failed
goto :copied

:no_write_access
echo.
echo   "%APPDIR%" cannot be written to without administrator rights,
echo   so Swoop is being installed in your own user folder instead.
echo   Nothing in "%APPDIR%" is changed.
echo.
set "USEDFALLBACK=1"
set "TARGET=%LOCALAPPDATA%\Swoop\app"
goto :copy_to_fallback

:copy_failed
echo.
echo   Windows would not let the files be copied into "%APPDIR%".
echo   That usually means the folder needs administrator rights, or Swoop
echo   is still running. Installing into your own user folder instead.
echo.
set "USEDFALLBACK=1"
set "TARGET=%LOCALAPPDATA%\Swoop\app"

:copy_to_fallback
if "%LOCALAPPDATA%"=="" set "TARGET=%USERPROFILE%\Swoop\app"
if not exist "%TARGET%" mkdir "%TARGET%" >nul 2>nul
robocopy "%DIR%" "%TARGET%" /E /XF update-swoop.bat /R:1 /W:1 /NFL /NDL /NJH /NJS /NP /LOG+:"%LOG%" >nul 2>&1
set "RC=%ERRORLEVEL%"
if errorlevel 8 goto :fail_copy
echo         ok

:copied
del "%ZIP%" >nul 2>nul
rmdir /s /q "%DIR%" >nul 2>nul

echo.
echo   Updated. Swoop now lives in: "%TARGET%"
if defined USEDFALLBACK echo   A "Swoop" shortcut has been put on your desktop for next time.
if not defined USEDFALLBACK goto :launch_here

"%PS%" -NoProfile -Command "try { $s=(New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath('Desktop') + '\Swoop.lnk'); $s.TargetPath='%TARGET%\start-swoop.bat'; $s.WorkingDirectory='%TARGET%'; $s.Save() } catch { }" >nul 2>&1

if not exist "%APPDIR%\node_modules\electron\dist\electron.exe" goto :launch_here
echo   Starting Swoop with the engine already on this PC ...
start "" "%APPDIR%\node_modules\electron\dist\electron.exe" "%TARGET%"
exit /b 0

:launch_here
echo.
echo   Starting Swoop ...
call "%TARGET%\start-swoop.bat"
exit /b 0

:fail_download
echo         FAILED.
echo.
echo   STEP 1 of 3 failed: Swoop could not be downloaded.
echo   Address: %URL%
echo   Destination: %ZIP%
goto :show_reason

:fail_unzip
echo         FAILED.
echo.
echo   STEP 2 of 3 failed: the download arrived but could not be unpacked.
echo   File: %ZIP%
goto :show_reason

:fail_copy
echo         FAILED.
echo.
echo   STEP 3 of 3 failed: the files could not be copied.
echo   From: %DIR%
echo   To:   %TARGET%
echo   robocopy exit code: %RC%
echo   Some files may already have been copied, so Swoop may not start until
echo   this finishes. Running this file again is safe.
goto :show_reason

:show_reason
echo.
echo   What Windows said:
if exist "%LOG%" "%PS%" -NoProfile -Command "Get-Content -LiteralPath '%LOG%' -Tail 8" 2>nul
echo.
echo   Send a photo of this window to Jimmy.
echo   (The full log is in: %LOG%)
echo.
pause
exit /b 1
