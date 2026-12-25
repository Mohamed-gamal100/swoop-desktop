@echo off
setlocal EnableExtensions
cd /d "%~dp0"
title Swoop
set "LOG=%~dp0swoop-start-log.txt"
> "%LOG%" echo Swoop start log %DATE% %TIME%
>> "%LOG%" echo Folder: %CD%
echo.
echo   Swoop
echo   =====
echo.

if not exist "%~dp0main.js" goto :no_main

set "EXE="
if exist "%~dp0node_modules\electron\dist\electron.exe" set "EXE=%~dp0node_modules\electron\dist\electron.exe"
if defined EXE goto :try1
if exist "%LOCALAPPDATA%\Swoop\electron\electron.exe" set "EXE=%LOCALAPPDATA%\Swoop\electron\electron.exe"
if defined EXE goto :try1
>> "%LOG%" echo No engine next to the app. Handing over to start-swoop.bat to download it.
if exist "%~dp0start-swoop.bat" call "%~dp0start-swoop.bat"
if not exist "%~dp0start-swoop.bat" >> "%LOG%" echo start-swoop.bat is not in this folder either.
goto :failed

:try1
>> "%LOG%" echo Engine: %EXE%
>> "%LOG%" echo Attempt 1: "%EXE%" "%~dp0main.js"
echo   Starting Swoop (1 of 3) ...
start "" "%EXE%" "%~dp0main.js" > "%TEMP%\swoop-try1.txt" 2>&1
timeout /t 6 /nobreak >nul
tasklist /fi "imagename eq electron.exe" 2>nul | find /i "electron.exe" >nul
if not errorlevel 1 goto :started
>> "%LOG%" echo Attempt 1 ended without a Swoop process.

:try2
>> "%LOG%" echo Attempt 2: "%EXE%" "%~dp0."
echo   Starting Swoop (2 of 3) ...
start "" "%EXE%" "%~dp0." > "%TEMP%\swoop-try2.txt" 2>&1
timeout /t 6 /nobreak >nul
tasklist /fi "imagename eq electron.exe" 2>nul | find /i "electron.exe" >nul
if not errorlevel 1 goto :started
>> "%LOG%" echo Attempt 2 ended without a Swoop process.

:try3
if not exist "%~dp0start-swoop.bat" goto :failed
>> "%LOG%" echo Attempt 3: start-swoop.bat
echo   Starting Swoop (3 of 3) ...
call "%~dp0start-swoop.bat"
tasklist /fi "imagename eq electron.exe" 2>nul | find /i "electron.exe" >nul
if not errorlevel 1 goto :started
goto :failed

:started
>> "%LOG%" echo Swoop is running.
echo.
echo   Swoop is running. You can close this window.
timeout /t 3 /nobreak >nul
exit /b 0

:no_main
>> "%LOG%" echo main.js is not in this folder, so there is no app to start here.
goto :failed

:failed
>> "%LOG%" echo --- what the app wrote about itself:
if exist "%~dp0swoop-startup.log" type "%~dp0swoop-startup.log" >> "%LOG%"
if exist "%TEMP%\swoop-startup.log" type "%TEMP%\swoop-startup.log" >> "%LOG%"
>> "%LOG%" echo --- attempt 1 output:
if exist "%TEMP%\swoop-try1.txt" type "%TEMP%\swoop-try1.txt" >> "%LOG%"
>> "%LOG%" echo --- attempt 2 output:
if exist "%TEMP%\swoop-try2.txt" type "%TEMP%\swoop-try2.txt" >> "%LOG%"
echo.
echo   Swoop did not start. Everything it said is in this file:
echo     %LOG%
echo.
type "%LOG%"
echo.
echo   Send a photo of this window, or send that file.
echo.
pause
exit /b 1
