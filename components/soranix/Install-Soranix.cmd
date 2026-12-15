@echo off
setlocal
powershell.exe -NoProfile -File "%~dp0Install-Soranix.ps1" %*
if errorlevel 1 (
  echo Setup did not complete. Review the PowerShell message above.
  exit /b 1
)
