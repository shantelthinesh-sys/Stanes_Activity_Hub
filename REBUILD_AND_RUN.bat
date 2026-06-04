@echo off
echo ========================================
echo  COMPLETE FLUTTER APP REBUILD
echo ========================================
echo.

echo [1/6] Stopping any running Flutter processes...
taskkill /F /IM dart.exe 2>nul
taskkill /F /IM flutter.exe 2>nul
timeout /t 2 /nobreak >nul

echo.
echo [2/6] Cleaning build cache...
call flutter clean
if %errorlevel% neq 0 (
    echo ERROR: Flutter clean failed!
    pause
    exit /b 1
)

echo.
echo [3/6] Deleting additional cache files...
if exist build rmdir /s /q build
if exist .dart_tool rmdir /s /q .dart_tool
if exist .flutter-plugins-dependencies del /q .flutter-plugins-dependencies
if exist android\app\build rmdir /s /q android\app\build

echo.
echo [4/6] Getting Flutter packages...
call flutter pub get
if %errorlevel% neq 0 (
    echo ERROR: Flutter pub get failed!
    pause
    exit /b 1
)

echo.
echo [5/6] Checking connected devices...
call flutter devices

echo.
echo [6/6] Building and running on phone...
echo This will take 2-5 minutes on first run...
echo.
call flutter run -d 10BF1Q11BH008T2 --no-cache

pause
