# Antivirus Application Build Script
# This script builds both the C++ service and Tauri client components

Write-Host "============================================"
Write-Host "Building Antivirus Application"
Write-Host "============================================"

# Check prerequisites
Write-Host "Checking prerequisites..."

# Check CMake
try {
    $cmakeVersion = cmake --version 2>$null
    Write-Host "CMake found: $($cmakeVersion[0])"
}
catch {
    Write-Host "CMake not found. Please install CMake and add it to PATH."
    exit 1
}

# Check Rust
try {
    $rustVersion = rustc --version 2>$null
    Write-Host "Rust found: $rustVersion"
}
catch {
    Write-Host "Rust not found. Please install Rust."
    exit 1
}

# Check Node.js
try {
    $nodeVersion = node --version 2>$null
    Write-Host "Node.js found: $nodeVersion"
}
catch {
    Write-Host "Node.js not found. Please install Node.js."
    exit 1
}

# Set paths
$rootDir = Get-Location
$serviceDir = Join-Path $rootDir "service"
$clientDir = Join-Path $rootDir "client"

Write-Host ""
Write-Host "============================================"
Write-Host "Building Windows Service (C++)"
Write-Host "============================================"

# Create service build directory
$serviceBuildDir = Join-Path $serviceDir "build"
if (!(Test-Path $serviceBuildDir)) {
    New-Item -ItemType Directory -Path $serviceBuildDir -Force | Out-Null
    Write-Host "Created build directory: $serviceBuildDir"
}

Set-Location $serviceBuildDir

# Configure with CMake
Write-Host "Configuring CMake..."
try {
    cmake .. -G "Visual Studio 17 2022" -A x64
    if ($LASTEXITCODE -ne 0) {
        throw "CMake configuration failed"
    }
    Write-Host "CMake configuration successful"
}
catch {
    Write-Host "CMake configuration failed: $_"
    Set-Location $rootDir
    exit 1
}

# Build the service
Write-Host "Building service..."
try {
    cmake --build . --config Release
    if ($LASTEXITCODE -ne 0) {
        throw "Service build failed"
    }
    Write-Host "Service build successful"
    
    # Check if executable was created
    $serviceExe = Join-Path $serviceBuildDir "bin\Release\AntivirusService.exe"
    if (Test-Path $serviceExe) {
        Write-Host "Service executable created: $serviceExe"
    } else {
        Write-Host "Service executable not found at expected location"
    }
}
catch {
    Write-Host "Service build failed: $_"
    Set-Location $rootDir
    exit 1
}

Set-Location $rootDir

Write-Host ""
Write-Host "============================================"
Write-Host "Building Tauri Client"
Write-Host "============================================"

Set-Location $clientDir

# Install npm dependencies
Write-Host "Installing npm dependencies..."
try {
    npm install
    if ($LASTEXITCODE -ne 0) {
        throw "npm install failed"
    }
    Write-Host "npm dependencies installed"
}
catch {
    Write-Host "npm install failed: $_"
    Set-Location $rootDir
    exit 1
}

# Build frontend
Write-Host "Building frontend..."
try {
    npm run build
    if ($LASTEXITCODE -ne 0) {
        throw "Frontend build failed"
    }
    Write-Host "Frontend build successful"
}
catch {
    Write-Host "Frontend build failed: $_"
    Set-Location $rootDir
    exit 1
}

# Build Tauri application
Write-Host "Building Tauri application..."
try {
    # Create simple icons if they don't exist
    $iconsDir = Join-Path $clientDir "src-tauri\icons"
    if (!(Test-Path $iconsDir)) {
        New-Item -ItemType Directory -Path $iconsDir -Force | Out-Null
        
        # Create a simple placeholder ICO file (minimal valid ICO)
        $icoPath = Join-Path $iconsDir "icon.ico"
        # This is a minimal valid ICO file header
        $icoBytes = [byte[]](0x00,0x00,0x01,0x00,0x01,0x00,0x20,0x20,0x00,0x00,0x01,0x00,0x20,0x00,0xA8,0x10,0x00,0x00,0x16,0x00,0x00,0x00)
        # Add minimal bitmap data
        $bitmapData = New-Object byte[] 4264
        $allBytes = $icoBytes + $bitmapData
        [System.IO.File]::WriteAllBytes($icoPath, $allBytes)
        
        Write-Host "Created placeholder icon: $icoPath"
    }
    
    cargo tauri build --no-bundle
    if ($LASTEXITCODE -ne 0) {
        throw "Tauri build failed"
    }
    Write-Host "Tauri application build successful"
    
    # Check if client executable was created
    $clientExe = Join-Path $clientDir "src-tauri\target\release\antivirus-client.exe"
    if (Test-Path $clientExe) {
        Write-Host "Client executable created: $clientExe"
    } else {
        Write-Host "Client executable not found at expected location"
    }
}
catch {
    Write-Host "Tauri build failed: $_"
    Set-Location $rootDir
    exit 1
}

Set-Location $rootDir

Write-Host ""
Write-Host "============================================"
Write-Host "Build Summary"
Write-Host "============================================"

$serviceExe = Join-Path $serviceDir "build\bin\Release\AntivirusService.exe"
$clientExe = Join-Path $clientDir "src-tauri\target\release\antivirus-client.exe"

if (Test-Path $serviceExe) {
    Write-Host "Service: $serviceExe"
    $serviceSize = [math]::Round((Get-Item $serviceExe).Length / 1KB, 2)
    Write-Host "  Size: $serviceSize KB"
} else {
    Write-Host "Service: Not built"
}

if (Test-Path $clientExe) {
    Write-Host "Client: $clientExe"
    $clientSize = [math]::Round((Get-Item $clientExe).Length / 1MB, 2)
    Write-Host "  Size: $clientSize MB"
} else {
    Write-Host "Client: Not built"
}

Write-Host ""
Write-Host "============================================"
Write-Host "Next Steps"
Write-Host "============================================"
Write-Host "To test the application:"
Write-Host "1. Install the service (run as Administrator):"
Write-Host "   `"$serviceExe`" -install"
Write-Host ""
Write-Host "2. Start the service:"
Write-Host "   net start AntivirusService"
Write-Host ""
Write-Host "3. Run the client:"
Write-Host "   `"$clientExe`""
Write-Host ""
Write-Host "Build completed successfully!"
