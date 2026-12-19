@echo off
setlocal
set PYTHONUTF8=1
where py.exe >nul 2>nul
if errorlevel 1 (
    python "%~dp0make_client.py" "%~1"
) else (
    py -3 "%~dp0make_client.py" "%~1"
)
pause
