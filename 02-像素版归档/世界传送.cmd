@echo off
setlocal
if exist "%~dp0build\LiujinRoad-13\Watermill.exe" (
    start "" "%~dp0build\LiujinRoad-13\Watermill.exe"
    exit /b 0
)
set "engine=%~dp0tools\Godot_v4.8-stable_win64.exe"
if not exist "%engine%" set "engine=godot"
if not exist "%~dp0game\.godot\global_script_class_cache.cfg" (
    start "" /wait "%engine%" --headless --path "%~dp0game" --import
    if errorlevel 1 (
        echo Godot import failed. Check your Godot 4.8 installation.
        pause
        exit /b 1
    )
)
start "" "%engine%" --path "%~dp0game" %*
