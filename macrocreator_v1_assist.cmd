@echo off
set "AHK=%LOCALAPPDATA%\AutoHotkey\v1.1.37.02\AutoHotkeyU64.exe"
set "SCRIPT=%~dp0src\wechat_sign_macrocreator.ahk"

if not exist "%AHK%" (
  echo AutoHotkey v1 runner not found:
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

"%AHK%" "%SCRIPT%" %*
