@echo off
setlocal EnableExtensions DisableDelayedExpansion
if "%~1"=="" (
    echo Usage: call build-common.bat apk --release 1>&2
    exit /b 2
)
where flutter >nul 2>&1 || (
    echo Flutter was not found on PATH. 1>&2
    exit /b 1
)
if not defined FLUTTER_STORAGE_BASE_URL set "FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn"
if defined GAME_SERVICE_URL goto build
where node.exe >nul 2>&1 || goto build
pushd "%~dp0" || exit /b 1
for /f "delims=" %%I in ('node get-lan-ip.js') do set "GAME_SERVICE_URL=http://%%I:9000/"
popd

:build
pushd "%~dp0..\project" || exit /b 1
if defined GAME_SERVICE_URL (
    echo GameService "%GAME_SERVICE_URL%"
    call flutter build %* "--dart-define=GAME_SERVICE_URL=%%GAME_SERVICE_URL%%"
) else (
    echo Using the client's platform default for GameService. 1>&2
    call flutter build %*
)
set "rc=%errorlevel%"
popd
exit /b %rc%
