@echo off
set "godot_engine=%~dp0..\..\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if not exist "%godot_engine%" set "godot_engine=%~dp0..\..\..\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if exist "%godot_engine%" (
    start "" "%godot_engine%" --path "%~dp0."
) else (
    echo Import project.godot into your installed Godot 4 editor and press F5.
    pause
)
