@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "env_dir=%~dp0.venv"
set "python_exe=%env_dir%\Scripts\python.exe"
if exist "%python_exe%" goto check
where py.exe >nul 2>&1
if errorlevel 1 (
    python -m venv "%env_dir%" 1>&2
) else (
    py -3 -m venv "%env_dir%" 1>&2
)
if errorlevel 1 exit /b 1

:check
"%python_exe%" -I -c "import sys; sys.exit(0 if sys.prefix != sys.base_prefix and sys.version_info >= (3, 10) else 'Expected a Python 3.10+ virtual environment')"
if errorlevel 1 exit /b 1
"%python_exe%" -I -c "from importlib.util import find_spec; raise SystemExit(any(find_spec(name) is None for name in ('cairosvg', 'PIL')))"
if errorlevel 1 (
    "%python_exe%" -I -m pip install --disable-pip-version-check CairoSVG Pillow 1>&2
    if errorlevel 1 exit /b 1
)
"%python_exe%" -I -c "import sys; print(sys.executable)"
exit /b %errorlevel%
