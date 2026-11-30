param(
    [ValidateRange(1, 65535)]
    [int]$Port = 8000,
    [string]$PhpPath
)

$ErrorActionPreference = 'Stop'
$backendDirectory = $PSScriptRoot
if ($PhpPath) {
    if (-not (Test-Path -LiteralPath $PhpPath -PathType Leaf)) {
        throw "The PHP executable was not found at '$PhpPath'. Pass the full path to php.exe with -PhpPath."
    }
    $phpExecutable = (Resolve-Path -LiteralPath $PhpPath).Path
} else {
    $php = Get-Command php -ErrorAction SilentlyContinue
    if (-not $php) {
        throw 'PHP was not found on PATH. Install PHP 8.3 or newer, add php.exe to PATH, or pass its full path with -PhpPath.'
    }
    $phpExecutable = $php.Source
}

if (-not (Test-Path -LiteralPath (Join-Path $backendDirectory 'vendor/autoload.php'))) {
    throw 'Laravel dependencies are missing. From the backend folder, run: composer install'
}

if (-not (Test-Path -LiteralPath (Join-Path $backendDirectory '.env'))) {
    throw 'backend/.env is missing. From the backend folder, run: Copy-Item .env.example .env; php artisan key:generate; then configure the MySQL settings.'
}

$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Any, $Port)
try {
    $listener.Start()
} catch [System.Net.Sockets.SocketException] {
    throw "Port $Port is already in use. Check the existing server at http://127.0.0.1:$Port/api/v1/health or choose another port with -Port."
} finally {
    $listener.Stop()
}

Write-Host "Starting Raj Silver Industries API on http://0.0.0.0:$Port"
Write-Host "Health check on this computer: http://127.0.0.1:$Port/api/v1/health"
Write-Host "Emulator-only direct URL: http://10.0.2.2:$Port/api/v1/health"
Write-Host "USB-connected devices use ADB reverse and http://127.0.0.1:$Port/api/v1/health."
Write-Host 'run-android-emulator.ps1 supports emulators and USB-connected Android phones; pass -DeviceId when multiple targets are connected.'
Write-Host 'Keep this PowerShell window open. This script does not run migrations or modify the database.'

Push-Location $backendDirectory
try {
    & $phpExecutable artisan serve --host=0.0.0.0 "--port=$Port"
    if ($LASTEXITCODE -ne 0) {
        throw "Laravel server exited with code $LASTEXITCODE. Review the Laravel error output above."
    }
} finally {
    Pop-Location
}
