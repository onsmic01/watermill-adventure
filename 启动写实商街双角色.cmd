@echo off
chcp 65001 >nul
setlocal
set "GAME=%~dp001-新画风\windfield\play\game"
if not defined GODOT for %%G in ("%~dp001-新画风\tools\Godot*win64.exe" "%~dp0..\异世界冒险\tools\Godot*win64.exe") do if not defined GODOT if exist "%%~fG" set "GODOT=%%~fG"
if not defined GODOT for %%G in (godot.exe) do set "GODOT=%%~$PATH:G"
if not exist "%GODOT%" (
 echo 请检查 Godot 4.8 安装路径
 pause
 exit /b 1
)
if not exist "%GAME%\project.godot" exit /b 2
if "%~1"=="--check" (
 echo "%GODOT%" "%GAME%"
 exit /b 0
)
if not exist "%GAME%\.godot\imported" (
 "%GODOT%" --headless --editor --import --path "%GAME%"
 if errorlevel 1 exit /b 3
)
start "" "%GODOT%" --path "%GAME%" -- --market-street --admin
