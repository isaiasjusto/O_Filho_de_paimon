@echo off
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0Tools\Unreal.ps1" -Action PlayCity %*
if errorlevel 1 pause
