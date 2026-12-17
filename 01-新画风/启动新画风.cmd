@echo off
setlocal
set "engine=%~dp0tools\Godot_v4.8-stable_win64_console.exe"
if not exist "%engine%" set "engine=godot"
pwsh -NoProfile -File "%~dp0daylight\start.ps1" -Godot "%engine%"
if errorlevel 1 pause
