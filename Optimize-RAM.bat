@echo off
title RAM Optimization Toolkit
color 0A

echo ============================================
echo  RAM OPTIMIZATION TOOLKIT
echo ============================================
echo.
echo [1] Set pagefile to 4-8 GB (REQUIRES ADMIN + REBOOT)
echo [2] Kill non-system apps NOW (free RAM immediately)
echo [3] Disable Discord hardware acceleration
echo [4] Create Chrome "Memory Limited" shortcut
echo [5] Run ALL optimizations
echo [0] Exit
echo.
set /p choice="Select option: "

if "%choice%"=="1" goto pagefile
if "%choice%"=="2" goto killapps
if "%choice%"=="3" goto discord
if "%choice%"=="4" goto chromeshortcut
if "%choice%"=="5" goto all
if "%choice%"=="0" goto end

:pagefile
echo.
echo Running pagefile configuration (needs Admin)...
echo Right-click this window title bar -> "Run as Administrator" if not already elevated.
powershell -ExecutionPolicy Bypass -File "%USERPROFILE%\Set-Pagefile.ps1"
pause
goto end

:killapps
echo.
echo Killing non-system apps...
powershell -ExecutionPolicy Bypass -File "%USERPROFILE%\Kill-NonSystemApps.ps1"
pause
goto end

:discord
echo.
echo Applying Discord registry tweaks...
reg import "%USERPROFILE%\Disable-Discord-HWAccel.reg"
echo Done. Restart Discord.
pause
goto end

:chromeshortcut
echo.
echo Creating Chrome Memory Limited shortcut...
powershell -ExecutionPolicy Bypass -File "%USERPROFILE%\Create-Chrome-Shortcut.ps1"
pause
goto end

:all
echo.
echo Running ALL optimizations...
echo.
echo [1/4] Pagefile (needs Admin + Reboot)...
powershell -ExecutionPolicy Bypass -File "%USERPROFILE%\Set-Pagefile.ps1"
echo.
echo [2/4] Killing apps...
powershell -ExecutionPolicy Bypass -File "%USERPROFILE%\Kill-NonSystemApps.ps1"
echo.
echo [3/4] Discord tweaks...
reg import "%USERPROFILE%\Disable-Discord-HWAccel.reg"
echo.
echo [4/4] Chrome shortcut...
powershell -ExecutionPolicy Bypass -File "%USERPROFILE%\Create-Chrome-Shortcut.ps1"
echo.
echo ============================================
echo ALL DONE! Reboot for pagefile changes.
echo ============================================
pause
goto end

:end
echo Goodbye!