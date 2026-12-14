@echo off
setlocal EnableExtensions DisableDelayedExpansion
call "%~dp0build-common.bat" windows --release
if errorlevel 1 exit /b %errorlevel%

set "arch=x64"
if /i "%PROCESSOR_ARCHITECTURE%"=="ARM64" set "arch=arm64"
if /i "%PROCESSOR_ARCHITEW6432%"=="ARM64" set "arch=arm64"
set "bundle=%~dp0..\project\build\windows\%arch%\runner\Release"
if not exist "%bundle%\SakuraGame.exe" (
    echo Missing Windows application in "%bundle%". 1>&2
    exit /b 1
)
if not exist "%~dp0Release\" mkdir "%~dp0Release" || exit /b 1
set "archive=%~dp0Release\SakuraGame-windows-%arch%.zip"
rem Archive the entire runner directory. The executable needs its DLLs and data.
powershell.exe -NoProfile -NonInteractive -Command ^
    "$ErrorActionPreference='Stop'; Add-Type -AssemblyName System.IO.Compression.FileSystem;" ^
    "$tmp=$env:archive+'.'+[guid]::NewGuid()+'.tmp'; try {" ^
    "[IO.Compression.ZipFile]::CreateFromDirectory($env:bundle,$tmp);" ^
    "Move-Item -LiteralPath $tmp -Destination $env:archive -Force" ^
    "} finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp } }"
if errorlevel 1 exit /b 1
echo Release ZIP: "%archive%"
exit /b 0
