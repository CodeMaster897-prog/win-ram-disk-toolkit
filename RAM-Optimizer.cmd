@echo off
rem Launches the picker UI. Double-click this, or run the built .exe.
rem -STA is required for WinForms; powershell.exe defaults to it, pwsh.exe does not.
start "" powershell.exe -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0scripts\Optimize-RAM-GUI.ps1"
