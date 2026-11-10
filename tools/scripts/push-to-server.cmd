@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0push-to-server.ps1" %*
set "result=%errorlevel%"
pause
exit /b %result%
