@echo off
setlocal
cd /d "%~dp0"
set "engine=%~dp0..\..\tools\Godot_v4.8-stable_win64.exe"
if not exist "%engine%" set "engine=godot.exe"
if "%engine%"=="godot.exe" (
  where godot.exe >nul 2>&1 || (echo Godot 4.8 required. See README.md & pause & exit /b 1)
)
if not exist "game\.godot\imported" (
  "%engine%" --headless --path game --import
  if errorlevel 1 exit /b 1
)
start "" "%engine%" --path game -- --market-street
