@echo off
echo ============================================
echo Building Antivirus Application - Simple Build
echo ============================================

echo Checking prerequisites...

:: Check CMake
cmake --version >nul 2>&1
if errorlevel 1 (
    echo ✗ CMake not found. Please install CMake and add it to PATH.
    pause
    exit /b 1
)
echo ✓ CMake found

:: Check Rust
rustc --version >nul 2>&1
if errorlevel 1 (
    echo ✗ Rust not found. Please install Rust.
    pause
    exit /b 1
)
echo ✓ Rust found

:: Check Node.js
node --version >nul 2>&1
if errorlevel 1 (
    echo ✗ Node.js not found. Please install Node.js.
    pause
    exit /b 1
)
echo ✓ Node.js found

echo.
echo ============================================
echo Building Windows Service (C++)
echo ============================================

:: Create build directory
if not exist "service\build" mkdir "service\build"
cd service\build

:: Configure CMake
echo Configuring CMake...
cmake .. -G "Visual Studio 17 2022" -A x64
if errorlevel 1 (
    echo ✗ CMake configuration failed
    cd ..\..
    pause
    exit /b 1
)
echo ✓ CMake configuration successful

:: Build service
echo Building service...
cmake --build . --config Release
if errorlevel 1 (
    echo ✗ Service build failed
    cd ..\..
    pause
    exit /b 1
)

if exist "bin\Release\AntivirusService.exe" (
    echo ✓ Service executable created
) else (
    echo ⚠ Service executable not found at expected location
)

cd ..\..

echo.
echo ============================================
echo Building Tauri Client
echo ============================================

cd client

:: Install npm dependencies
echo Installing npm dependencies...
npm install
if errorlevel 1 (
    echo ✗ npm install failed
    cd ..
    pause
    exit /b 1
)
echo ✓ npm dependencies installed

:: Build frontend
echo Building frontend...
npm run build
if errorlevel 1 (
    echo ✗ Frontend build failed
    cd ..
    pause
    exit /b 1
)
echo ✓ Frontend build successful

:: Create icons directory if needed
if not exist "src-tauri\icons" mkdir "src-tauri\icons"

:: Create minimal ICO file if it doesn't exist
if not exist "src-tauri\icons\icon.ico" (
    echo Creating placeholder icon...
    :: Create a minimal ICO file using PowerShell
    powershell -Command "$bytes = [byte[]](0,0,1,0,1,0,32,32,0,0,1,0,32,0,168,16,0,0,22,0,0,0) + (New-Object byte[] 4264); [System.IO.File]::WriteAllBytes('src-tauri\icons\icon.ico', $bytes)"
    echo ✓ Placeholder icon created
)

:: Build Tauri application
echo Building Tauri application...
cargo tauri build --no-bundle
if errorlevel 1 (
    echo ✗ Tauri build failed
    cd ..
    pause
    exit /b 1
)

if exist "src-tauri\target\release\antivirus-client.exe" (
    echo ✓ Client executable created
) else (
    echo ⚠ Client executable not found at expected location
)

cd ..

echo.
echo ============================================
echo Build Summary
echo ============================================

if exist "service\build\bin\Release\AntivirusService.exe" (
    echo ✓ Service: service\build\bin\Release\AntivirusService.exe
) else (
    echo ✗ Service: Not built
)

if exist "client\src-tauri\target\release\antivirus-client.exe" (
    echo ✓ Client: client\src-tauri\target\release\antivirus-client.exe
) else (
    echo ✗ Client: Not built
)

echo.
echo ============================================
echo Build completed! 
echo ============================================
echo.
echo To test the application:
echo 1. Install the service as Administrator:
echo    "service\build\bin\Release\AntivirusService.exe" -install
echo.
echo 2. Start the service:
echo    net start AntivirusService
echo.
echo 3. Run the client:
echo    "client\src-tauri\target\release\antivirus-client.exe"
echo.
pause
