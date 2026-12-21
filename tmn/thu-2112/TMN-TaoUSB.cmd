@echo off
rem TMN - Tao USB cuu ho (chay quyen quan tri)
net session >nul 2>&1
if errorlevel 1 (
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0TMN-TaoUSB.ps1" %*
