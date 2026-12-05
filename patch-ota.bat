@echo off
echo ========================================================
echo   BUOY ERP - 1-Click Silent OTA Patch (Shorebird)
echo ========================================================
echo.

where shorebird >nul 2>&1
if %errorlevel% neq 0 (
    set "PATH=%USERPROFILE%\.shorebird\bin;%PATH%"
)

if not exist "shorebird.yaml" (
    echo [ERROR] shorebird.yaml not found!
    echo Run "shorebird login" and "shorebird init" first.
    pause
    exit /b 1
)

echo Publishing silent OTA patch to Android clients...
call shorebird patch android
if %errorlevel% neq 0 (
    echo [ERROR] Shorebird patch failed. Make sure you ran "shorebird release android" first.
    pause
    exit /b %errorlevel%
)

echo.
echo ========================================================
echo   SUCCESS! Silent OTA patch published.
echo   Clients will update automatically on next app launch!
echo ========================================================
pause
