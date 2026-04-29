@echo off
setlocal

set "ROOT_DIR=%~dp0.."
set "PYTHON_EXE=%ROOT_DIR%\.venv\Scripts\python.exe"
set "SCRIPT_PATH=%ROOT_DIR%\src\work_journal_agent.py"
set "CONFIG_PATH=%ROOT_DIR%\config\journal_config.json"

if not exist "%PYTHON_EXE%" (
  echo Python virtual environment was not found: "%PYTHON_EXE%"
  exit /b 1
)

"%PYTHON_EXE%" "%SCRIPT_PATH%" --config "%CONFIG_PATH%" %*
