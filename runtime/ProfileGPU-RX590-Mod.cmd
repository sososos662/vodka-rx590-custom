@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\port\Launch-RX590-Mod.ps1" -Mode Turbo -ProfileGPU %*
if errorlevel 1 pause
