@echo off
setlocal EnableExtensions DisableDelayedExpansion
call npm install yumu-static-server -g
exit /b %errorlevel%
