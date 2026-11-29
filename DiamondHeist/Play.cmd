@echo off
setlocal
set "godot_engine=%DIAMOND_HEIST_GODOT%"
if not defined godot_engine set "godot_engine=%~dp0..\..\..\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if exist "%godot_engine%" (
    start "" "%godot_engine%" --path "%~dp0." %*
    exit /b
)
echo Godot executable not found. Set DIAMOND_HEIST_GODOT to its full path,
echo or import project.godot in the Godot editor and press F5.
pause
exit /b 1
