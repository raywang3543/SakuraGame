@echo off
setlocal EnableExtensions DisableDelayedExpansion
if not exist "%~dp0apps\" mkdir "%~dp0apps" || exit /b 1
pushd "%~dp0apps" || exit /b 1
node "..\index.js" -p 9000 -cors --openindex --portal %*
set "rc=%errorlevel%"
popd
exit /b %rc%
