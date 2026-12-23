@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\port\Launch-RX590-Mod.ps1" -Mode Turbo -Resolution 1280x720 -Scale native %*
if errorlevel 1 pause
