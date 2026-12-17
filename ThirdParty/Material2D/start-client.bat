@echo off
setlocal EnableExtensions DisableDelayedExpansion
if /i "%~1"=="--help" goto usage
if /i "%~1"=="-h" goto usage
pushd "%~dp0" || exit /b 1
if not exist "node_modules\.bin\electron.cmd" goto install
if exist "node_modules\.bin\vite.cmd" goto launch
:install
call npm ci
if errorlevel 1 goto failed
:launch
node electron\launch.mjs %*
set "rc=%errorlevel%"
popd
exit /b %rc%
:failed
popd
exit /b 1
:usage
echo Usage: %~nx0 [--dev] [material-url]
exit /b 0
