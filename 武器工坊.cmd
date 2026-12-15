@echo off
setlocal
set "engine=%~dp0tools\Godot_v4.8-stable_win64.exe"
if not exist "%engine%" (
    echo Godot 4.8 not found in tools. See README.md.
    pause
    exit /b 1
)
start "" "%engine%" --path "%~dp0game" res://weapon_lab.tscn
