@echo off
setlocal
cd /d "%~dp0"
where py.exe >nul 2>nul
if errorlevel 1 (
    python relay.py
) else (
    py -3 relay.py
)
pause
