@echo off
setlocal
cd /d "%~dp0"
set "engine=%~dp0..\..\godot48\Godot_v4.8-stable_win64.exe"
if not exist "%engine%" set "engine=godot.exe"
if not exist "game\.godot\imported" (
  "%engine%" --headless --path game --import
  if errorlevel 1 exit /b 1
)
start "" "%engine%" --path game -- --admin

