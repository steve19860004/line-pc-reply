@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0line_ai_pc.ps1" -SelfTest
timeout /t 5
