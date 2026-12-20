@echo off
wsl.exe -d Debian --cd ~ --exec bash living-estimate/pilot/control start
if errorlevel 1 (
  echo Check docs\PILOT.md in your installer folder. Wait for any previous shutdown to finish.
  pause
)
