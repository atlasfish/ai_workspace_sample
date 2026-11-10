@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0build-emulator.ps1" %*
set "result=%errorlevel%"
pause
exit /b %result%
