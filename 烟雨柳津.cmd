@echo off
setlocal
if exist "%~dp0build\Liujin-04a\Liujin.exe" (
    start "" "%~dp0build\Liujin-04a\Liujin.exe"
    exit /b 0
)
set "engine=%~dp0tools\Godot_v4.8-stable_win64.exe"
if not exist "%engine%" set "engine=godot"
start "" "%engine%" --path "%~dp0game" res://jiangnan.tscn
