@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\port\Launch-RX590-Mod.ps1" -Mode Turbo -Upscaler fsr %*
if errorlevel 1 pause
