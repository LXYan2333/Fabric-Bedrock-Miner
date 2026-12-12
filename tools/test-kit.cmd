@echo off
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0test-kit.ps1" %*
if errorlevel 1 pause
