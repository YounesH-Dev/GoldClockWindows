@echo off
setlocal
set "SRC_DIR=%~dp0"
set "APP_DIR=%APPDATA%\GoldAnalogClock"
if not exist "%APP_DIR%" mkdir "%APP_DIR%"

powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -Command "Get-CimInstance Win32_Process -Filter 'Name=\"powershell.exe\"' -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*GoldAnalogClock.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }; Start-Sleep -Milliseconds 250"

copy /Y "%SRC_DIR%GoldAnalogClock.ps1" "%APP_DIR%\GoldAnalogClock.ps1" >nul

> "%APP_DIR%\LaunchSilent.vbs" (
  echo Set sh = CreateObject("WScript.Shell"^)
  echo sh.Run "powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ ^& "%APP_DIR%\GoldAnalogClock.ps1" ^& """", 0, False
)

start "" wscript.exe "%APP_DIR%\LaunchSilent.vbs"
exit /b 0
