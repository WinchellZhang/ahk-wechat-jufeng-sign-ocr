@echo off
set "AHK=C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe"
set "SCRIPT=%~dp0src\wechat_sign_automation.ahk"

if not exist "%AHK%" (
  echo AutoHotkey v2 runner not found:
  echo %AHK%
  pause
  exit /b 1
)

if not exist "%SCRIPT%" (
  echo Script not found:
  echo %SCRIPT%
  pause
  exit /b 1
)

"%AHK%" "%SCRIPT%" assist
echo.
echo AutoHotkey exited with code %ERRORLEVEL%.
pause
