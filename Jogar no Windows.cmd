@echo off
setlocal
pushd "%~dp0"
where godot.exe >nul 2>&1
if not errorlevel 1 (
  set "PAIMON_GODOT=godot.exe"
  goto launch
)
for /d %%G in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*") do (
  for %%E in ("%%~fG\Godot*_win64.exe") do (
    if exist "%%~fE" (
      set "PAIMON_GODOT=%%~fE"
      goto launch
    )
  )
)
echo Godot 4 nao encontrado. Abra project.godot em uma instalacao do Godot 4.
pause
exit /b 1

:launch
if not exist ".godot\imported" (
  start "" /wait "%PAIMON_GODOT%" --headless --path "%CD%" --editor --import --quit
  if errorlevel 1 exit /b 1
)
start "" "%PAIMON_GODOT%" --path "%CD%" %*
exit /b
