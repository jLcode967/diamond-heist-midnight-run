@echo off
setlocal EnableExtensions DisableDelayedExpansion
for %%D in ("%~dp0.") do set "project_dir=%%~fD"
set "godot_engine="

rem An explicit path wins. Accept optional surrounding quotes.
if defined DIAMOND_HEIST_GODOT (
    set "candidate=%DIAMOND_HEIST_GODOT:"=%"
    call :try_executable
    if defined godot_engine goto launch
    echo DIAMOND_HEIST_GODOT does not point to an existing .exe. Searching other locations.
)

rem Walk ancestors of the project so an extra ZIP extraction folder cannot
rem hide the shared Godot installation. The caller's directory is irrelevant.
set "search_dir=%project_dir%"
call :try_project_ancestors
if defined godot_engine goto launch
for %%D in ("%~dp0..\tools") do set "search_dir=%%~fD"
call :try_project_ancestors
call :try_godot_root
if defined godot_engine exit /b
for %%D in ("%search_dir%\..") do set "parent_dir=%%~fD"
if /i "%parent_dir%"=="%search_dir%" exit /b
set "search_dir=%parent_dir%"
goto try_project_ancestors

:try_godot_root
if defined godot_engine goto launch

rem Look in PATH only. Do not search the caller's current directory.
for %%N in (godot4.exe godot.exe) do (
    set "candidate=%%~$PATH:N"
    call :try_executable
    if defined godot_engine goto launch
)

if defined ProgramFiles (
    set "search_dir=%ProgramFiles%\Godot"
    call :try_project_ancestors
call :try_godot_root
if defined godot_engine exit /b
for %%D in ("%search_dir%\..") do set "parent_dir=%%~fD"
if /i "%parent_dir%"=="%search_dir%" exit /b
set "search_dir=%parent_dir%"
goto try_project_ancestors

:try_godot_root
    if defined godot_engine goto launch
)
if not "%ProgramFiles(x86)%"=="" (
    set "search_dir=%ProgramFiles(x86)%\Godot"
    call :try_project_ancestors
call :try_godot_root
if defined godot_engine exit /b
for %%D in ("%search_dir%\..") do set "parent_dir=%%~fD"
if /i "%parent_dir%"=="%search_dir%" exit /b
set "search_dir=%parent_dir%"
goto try_project_ancestors

:try_godot_root
    if defined godot_engine goto launch
)
if defined LOCALAPPDATA (
    for %%D in ("%LOCALAPPDATA%\Programs\Godot" "%LOCALAPPDATA%\Godot" "%LOCALAPPDATA%\Microsoft\WinGet\Links") do (
        set "search_dir=%%~fD"
        call :try_project_ancestors
call :try_godot_root
if defined godot_engine exit /b
for %%D in ("%search_dir%\..") do set "parent_dir=%%~fD"
if /i "%parent_dir%"=="%search_dir%" exit /b
set "search_dir=%parent_dir%"
goto try_project_ancestors

:try_godot_root
        if defined godot_engine goto launch
    )
)

echo Godot 4 executable not found.
echo Use an existing compatible Godot 4 installation in one of these ways:
echo   - Set DIAMOND_HEIST_GODOT to the full path of the Godot .exe.
echo   - Place the extracted Godot folder beside Play.cmd or in the repository root.
echo   - Make godot4.exe or godot.exe available on PATH.
echo Or open Godot, import "%project_dir%\project.godot", and press F5.
if "%~1"=="" pause
exit /b 1

:launch
call :assets_ready
if not errorlevel 1 goto play
echo Preparing Diamond Heist assets for first launch...
start "" /wait /D "%project_dir%" "%godot_engine%" --headless --editor --import --path "%project_dir%"
if errorlevel 1 goto import_failed
call :assets_ready
if errorlevel 1 goto import_failed

:play
start "" /D "%project_dir%" "%godot_engine%" --path "%project_dir%" %*
exit /b %errorlevel%

:assets_ready
if not exist "%project_dir%\.godot\imported\title_chase.png-*.ctex" exit /b 1
if not exist "%project_dir%\.godot\imported\midnight_theme.wav-*.sample" exit /b 1
if not exist "%project_dir%\.godot\imported\pursuit_layer.wav-*.sample" exit /b 1
exit /b 0

:import_failed
echo Godot could not import the game assets.
echo Open "%project_dir%\project.godot" in Godot 4.7.2 and allow the import to finish.
if "%~1"=="" pause
exit /b 1

:try_project_ancestors
call :try_godot_root
if defined godot_engine exit /b
for %%D in ("%search_dir%\..") do set "parent_dir=%%~fD"
if /i "%parent_dir%"=="%search_dir%" exit /b
set "search_dir=%parent_dir%"
goto try_project_ancestors

:try_godot_root
set "engine_dir=%search_dir%"
call :try_engine_directory
if defined godot_engine exit /b
for /d %%D in ("%search_dir%\Godot*") do (
    set "engine_dir=%%~fD"
    call :try_engine_directory
    if defined godot_engine exit /b
)
exit /b

:try_engine_directory
for %%F in ("%engine_dir%\godot4.exe" "%engine_dir%\godot.exe" "%engine_dir%\Godot_v4*.exe") do (
    set "candidate=%%~fF"
    call :try_executable
    if defined godot_engine exit /b
)
exit /b

:try_executable
if not defined candidate exit /b
rem Require a drive-absolute or UNC path, including for the override.
if not "%candidate:~1,2%"==":\" if not "%candidate:~0,2%"=="\\" exit /b
for %%F in ("%candidate%") do (
    if /i "%%~xF"==".exe" if exist "%%~fF" if not exist "%%~fF\" set "godot_engine=%%~fF"
)
exit /b
