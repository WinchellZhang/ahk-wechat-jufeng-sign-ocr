@echo off
set "AHK=C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe"
set "SCRIPT=%~dp0src\wechat_sign_automation.ahk"
set "SUPERVISOR=%~dp0tools\ahk_debug_supervisor.ps1"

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

if not exist "%SUPERVISOR%" (
  echo Debug supervisor not found:
  echo %SUPERVISOR%
  pause
  exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SUPERVISOR%" -ScriptPath "%SCRIPT%" -ScriptArgs assist
echo.
echo Debug supervisor exited with code %ERRORLEVEL%.
pause
