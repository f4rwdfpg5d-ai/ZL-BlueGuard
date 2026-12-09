@echo off
setlocal EnableExtensions
title ZL BlueGuard V6 - Animated Report One Click
cd /d "%~dp0"
net session >nul 2>&1
if not "%errorlevel%"=="0" (
  echo Requesting Administrator permission...
  powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)
set "SCANNER="
for %%F in ("%~dp0ZL_BlueGuard_V6_ULTIMATE*.ps1") do (
  if exist "%%~fF" set "SCANNER=%%~fF"
)
if not defined SCANNER (
  echo ERROR: Original ZL_BlueGuard_V6_ULTIMATE*.ps1 not found.
  echo Put this BAT and the original V6 PowerShell scanner in the same folder.
  pause
  exit /b 2
)
set "PATCHER=%~dp0ZL_BlueGuard_Apply_Animated_Design.ps1"
if not exist "%PATCHER%" (
  echo ERROR: ZL_BlueGuard_Apply_Animated_Design.ps1 is missing.
  pause
  exit /b 3
)
echo.
echo ================================================
echo   ZL BLUEGUARD V6 - ANIMATED REPORT EDITION
echo ================================================
echo Scanner: %SCANNER%
echo Read-only inspection. No automatic cleanup.
echo.
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%SCANNER%"
set "SCANRC=%errorlevel%"
if not "%SCANRC%"=="0" (
  echo.
  echo Scanner exited with code %SCANRC%.
  echo Existing report files have not been changed.
  pause
  exit /b %SCANRC%
)
echo.
echo Applying animated dashboard to newest V6 HTML report...
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -Command ^
 "$base='%~dp0Reports'; if (!(Test-Path $base)) { $base='%~dp0' }; $r=Get-ChildItem -Path $base -Filter 'ZL_BlueGuard_ULTIMATE_Report.html' -File -Recurse -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1; if (!$r) { Write-Error 'Could not find ZL_BlueGuard_ULTIMATE_Report.html under the tool folder.'; exit 4 }; & '%PATCHER%' -ReportPath $r.FullName"
set "PATCHRC=%errorlevel%"
echo.
if "%PATCHRC%"=="0" (
  echo SUCCESS: Animated report is ready.
  powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -Command ^
   "$base='%~dp0Reports'; if (!(Test-Path $base)) { $base='%~dp0' }; $r=Get-ChildItem -Path $base -Filter 'ZL_BlueGuard_ULTIMATE_Report.html' -File -Recurse -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1; if ($r) { Start-Process -FilePath $r.FullName } else { Write-Warning 'Report not found for auto-open.' }"
) else (
  echo Report enhancement failed with code %PATCHRC%.
)
echo.
pause
exit /b %PATCHRC%
