@echo off
setlocal
title RAM Optimization Toolkit

set "PS=powershell -NoProfile -ExecutionPolicy Bypass -File"
set "DIR=%~dp0"

:menu
cls
echo ============================================
echo  RAM OPTIMIZATION TOOLKIT
echo ============================================
echo.
echo  [1] Choose apps to close (opens picker UI)
echo  [2] Close apps using the saved selection
echo  [3] List all startup apps
echo  [4] Create Chrome "Memory Limited" shortcut (2 GB)
echo  [5] Disable Discord hardware acceleration
echo.
echo  --- needs an elevated prompt ---
echo  [6] Pin pagefile to 4-8 GB (reboot required)
echo  [7] Cap Steam / Epic launchers at 1 GB
echo  [8] Remove the Steam / Epic caps
echo.
echo  [0] Exit
echo.
set "choice="
set /p "choice=Select option: "

if "%choice%"=="1" goto picker
if "%choice%"=="2" goto killapps
if "%choice%"=="3" goto startup
if "%choice%"=="4" goto chromeshortcut
if "%choice%"=="5" goto discord
if "%choice%"=="6" goto pagefile
if "%choice%"=="7" goto limitlaunchers
if "%choice%"=="8" goto unlimitlaunchers
if "%choice%"=="0" goto end
echo.
echo Not a valid option.
pause
goto menu

:picker
start "" powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%DIR%scripts\Optimize-RAM-GUI.ps1"
goto end

:killapps
echo.
%PS% "%DIR%scripts\Kill-NonSystemApps.ps1"
pause
goto menu

:startup
echo.
%PS% "%DIR%scripts\List-StartupApps.ps1"
pause
goto menu

:chromeshortcut
echo.
%PS% "%DIR%scripts\Create-Chrome-Shortcut.ps1"
pause
goto menu

:discord
echo.
echo Applying Discord registry tweaks...
reg import "%DIR%registry\Disable-Discord-HWAccel.reg"
if errorlevel 1 (echo Import failed.) else (echo Done. Restart Discord.)
pause
goto menu

:pagefile
echo.
net session >nul 2>&1
if errorlevel 1 (
    echo This option needs an elevated prompt.
    echo Close this window, right-click Optimize-RAM.bat, and pick "Run as administrator".
    pause
    goto menu
)
%PS% "%DIR%scripts\Set-Pagefile.ps1"
pause
goto menu

:limitlaunchers
echo.
net session >nul 2>&1
if errorlevel 1 (
    echo This option needs an elevated prompt.
    pause
    goto menu
)
%PS% "%DIR%scripts\Limit-SteamEpic.ps1"
pause
goto menu

:unlimitlaunchers
echo.
net session >nul 2>&1
if errorlevel 1 (
    echo This option needs an elevated prompt.
    pause
    goto menu
)
%PS% "%DIR%scripts\Remove-SteamEpicLimits.ps1"
pause
goto menu

:end
endlocal
