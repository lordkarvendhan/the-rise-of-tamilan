@echo off
setlocal
set "GODOT=C:\Users\BusyBoy\Godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
  echo Godot not found at "%GODOT%"
  echo Edit run_game.bat and set GODOT to your Godot 4.7.2 executable.
  pause
  exit /b 1
)
"%GODOT%" --path "%~dp0"
