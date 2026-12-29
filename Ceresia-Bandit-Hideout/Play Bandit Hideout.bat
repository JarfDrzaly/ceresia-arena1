@echo off
set "GODOT=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" (
  echo Could not find Godot at:
  echo %GODOT%
  echo If you moved it, edit the GODOT line in this file.
  pause
  exit /b 1
)
rem First run of this version only: prepare the pictures.
if not exist "%~dp0.godot\pictures-hideout-4" (
  "%GODOT%" --headless --path "%~dp0." --import
  echo done> "%~dp0.godot\pictures-hideout-4"
)
start "" "%GODOT%" --path "%~dp0."
