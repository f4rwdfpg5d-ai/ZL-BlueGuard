@echo off
setlocal
title ZL BlueGuard V6 ULTIMATE - One Click Audit
net session >nul 2>&1
if not "%errorlevel%"=="0" (
  echo Requesting Administrator permission...
  powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)
set "SCRIPT=%~dp0ZL_BlueGuard_V6_ULTIMATE.ps1"
if not exist "%SCRIPT%" (
  echo ERROR: Script not found: %SCRIPT%
  pause
  exit /b 1
)
echo.
echo ============================================================
echo        ZL BLUEGUARD V6.0 ULTIMATE - PORTABLE AUDIT
echo ============================================================
echo Read-only inspection. No Defender dependency. No cleanup.
echo.
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -OpenReport
set "RC=%errorlevel%"
echo.
if "%RC%"=="0" (
 echo Audit completed. Open the Reports folder beside this launcher.
) else (
 echo Audit returned exit code %RC%. Keep this window open and take a photo.
)
pause
exit /b %RC%
