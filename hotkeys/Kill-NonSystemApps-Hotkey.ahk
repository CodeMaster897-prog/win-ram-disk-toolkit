; Kill Non-System Apps - Hotkey: Shift+L
; AutoHotkey v1. Place next to the repo root, or edit ScriptPath below.
;
; Shift+L        -> kill apps silently
; Ctrl+Shift+L   -> kill apps with a visible report window

#NoEnv
#SingleInstance Force
SendMode Input
SetWorkingDir %A_ScriptDir%

; Path to Kill-NonSystemApps.ps1 (repo layout: ../scripts/)
ScriptPath := A_ScriptDir . "\..\scripts\Kill-NonSystemApps.ps1"

; Shift+L -- silent
+L::
    Run, powershell -ExecutionPolicy Bypass -WindowStyle Hidden -File "%ScriptPath%"
    ToolTip, Killing non-system apps...
    SetTimer, ClearTip, -800
return

; Ctrl+Shift+L -- show output
^+L::
    Run, powershell -ExecutionPolicy Bypass -NoExit -File "%ScriptPath%"
return

ClearTip:
    ToolTip
return
