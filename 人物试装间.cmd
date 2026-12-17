@echo off
setlocal
cd /d "%~dp0"
if exist "build\BoneLab-R13\BoneLab.exe" (
    start "" "build\BoneLab-R13\BoneLab.exe"
    exit /b
)
if not exist "tools\Godot_v4.8-stable_win64_console.exe" (
    echo Godot 4.8 required. See README.md
    pause
    exit /b 1
)
if not exist "lab\addons\openbone\openbone.gdextension" (
    pwsh -NoProfile -File qa\setup-bone.ps1
    if errorlevel 1 exit /b 1
)
"tools\Godot_v4.8-stable_win64_console.exe" --headless --path lab --import
if errorlevel 1 exit /b 1
start "" "tools\Godot_v4.8-stable_win64.exe" --path lab
