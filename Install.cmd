@echo off
cd /d "%~dp0"
wsl.exe -d Debian --exec bash pilot/build
if errorlevel 1 goto failed
powershell.exe -NoProfile -Command "Copy-Item -LiteralPath 'pilot\Living Estimate.cmd' -Destination ([Environment]::GetFolderPath('Desktop')) -ErrorAction Stop"
if errorlevel 1 goto failed
pause
exit /b 0
:failed
echo Setup failed. Read docs\PILOT.md and the error above.
pause
exit /b 1
