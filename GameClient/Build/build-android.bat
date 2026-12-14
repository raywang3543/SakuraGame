@echo off
setlocal EnableExtensions DisableDelayedExpansion
if not exist "%~dp0key.properties" (
    echo Missing signing configuration "%~dp0key.properties" 1>&2
    exit /b 1
)
call "%~dp0build-common.bat" apk --release
if errorlevel 1 exit /b %errorlevel%

set "apk=%~dp0app-release.apk"
set "temp_apk=%~dp0.app-release.%RANDOM%.%RANDOM%.tmp"
if exist "%temp_apk%" exit /b 1
copy /b /y "%~dp0..\project\build\app\outputs\flutter-apk\app-release.apk" "%temp_apk%" >nul || goto failed
move /y "%temp_apk%" "%apk%" >nul || goto failed
echo Release APK: "%apk%"
exit /b 0

:failed
if exist "%temp_apk%" del /q "%temp_apk%"
echo Failed to copy the release APK. 1>&2
exit /b 1
