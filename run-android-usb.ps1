param(
    [ValidateRange(1, 65535)]
    [int]$Port = 8000,
    [string]$DeviceId = 'RZGL5296HKK',
    [string]$AdbPath = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe",
    [string]$PhpPath = 'F:\laragon\bin\php\php-8.3.36-Win32-vs16-x64\php.exe',
    [string]$MySqlPath = 'F:\laragon\bin\mysql\mysql-8.0.30-winx64\bin\mysqld.exe',
    [string]$MySqlDefaultsFile = 'F:\laragon\bin\mysql\mysql-8.0.30-winx64\my.ini',
    [string]$FlutterPath = 'C:\dartsdk\flutter\bin\flutter.bat',
    [switch]$PrepareOnly
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = $PSScriptRoot
$backendDirectory = Join-Path $repositoryRoot 'backend'

function Test-TcpPort {
    param(
        [string]$HostName,
        [int]$PortNumber,
        [int]$TimeoutMilliseconds = 800
    )

    $client = [System.Net.Sockets.TcpClient]::new()
    try {
        $pending = $client.BeginConnect($HostName, $PortNumber, $null, $null)
        if (-not $pending.AsyncWaitHandle.WaitOne($TimeoutMilliseconds)) {
            return $false
        }
        $client.EndConnect($pending)
        return $true
    } catch {
        return $false
    } finally {
        $client.Dispose()
    }
}

function Wait-ForPort {
    param(
        [string]$HostName,
        [int]$PortNumber,
        [int]$TimeoutSeconds
    )

    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    while ([DateTime]::UtcNow -lt $deadline) {
        if (Test-TcpPort -HostName $HostName -PortNumber $PortNumber) {
            return $true
        }
        Start-Sleep -Milliseconds 500
    }
    return $false
}

function Get-HealthyApi {
    try {
        return Invoke-RestMethod -Uri "http://127.0.0.1:$Port/api/v1/health" -TimeoutSec 3
    } catch {
        return $null
    }
}

if (-not (Test-TcpPort -HostName '127.0.0.1' -PortNumber 3306)) {
    if (-not (Test-Path -LiteralPath $MySqlPath -PathType Leaf)) {
        throw "MySQL is not running and mysqld.exe was not found at '$MySqlPath'. Start MySQL in Laragon or pass -MySqlPath."
    }
    if (-not (Test-Path -LiteralPath $MySqlDefaultsFile -PathType Leaf)) {
        throw "MySQL is not running and its config was not found at '$MySqlDefaultsFile'. Start MySQL in Laragon or pass -MySqlDefaultsFile."
    }

    Write-Host 'Starting the existing Laragon MySQL instance (no migrations or data reset).'
    $mysqlArguments = '--defaults-file="{0}"' -f $MySqlDefaultsFile
    Start-Process -FilePath $MySqlPath `
        -ArgumentList $mysqlArguments `
        -WorkingDirectory (Split-Path -Parent $MySqlPath) `
        -WindowStyle Hidden | Out-Null

    if (-not (Wait-ForPort -HostName '127.0.0.1' -PortNumber 3306 -TimeoutSeconds 45)) {
        throw 'MySQL did not open port 3306. Start it in Laragon and inspect its MySQL error log, then run this helper again.'
    }
}

$health = Get-HealthyApi
if ($health.data.status -ne 'ok' -or $health.data.database -ne 'ok') {
    if (-not (Test-Path -LiteralPath (Join-Path $backendDirectory 'vendor/autoload.php'))) {
        throw 'Laravel dependencies are missing. From backend/, run composer install.'
    }
    if (-not (Test-Path -LiteralPath (Join-Path $backendDirectory '.env'))) {
        throw 'backend/.env is missing. Configure the development environment before starting the API.'
    }
    if (-not (Test-Path -LiteralPath $PhpPath -PathType Leaf)) {
        throw "Laravel is not healthy and php.exe was not found at '$PhpPath'. Pass -PhpPath."
    }

    Write-Host 'Starting the Laravel API on port 8000.'
    $logDirectory = Join-Path $repositoryRoot '.tmp'
    New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null
    Start-Process -FilePath $PhpPath `
        -ArgumentList @('artisan', 'serve', '--host=0.0.0.0', "--port=$Port") `
        -WorkingDirectory $backendDirectory `
        -WindowStyle Hidden `
        -RedirectStandardOutput (Join-Path $logDirectory 'usb-api.stdout.log') `
        -RedirectStandardError (Join-Path $logDirectory 'usb-api.stderr.log') | Out-Null

    $deadline = [DateTime]::UtcNow.AddSeconds(45)
    do {
        Start-Sleep -Milliseconds 750
        $health = Get-HealthyApi
    } while (($health.data.status -ne 'ok' -or $health.data.database -ne 'ok') -and [DateTime]::UtcNow -lt $deadline)
}

if ($health.data.status -ne 'ok' -or $health.data.database -ne 'ok') {
    throw "Laravel/MySQL is not healthy at http://127.0.0.1:$Port/api/v1/health. Check backend/.env and .tmp/usb-api.stderr.log."
}

if (-not (Test-Path -LiteralPath $AdbPath -PathType Leaf)) {
    throw "ADB was not found at '$AdbPath'. Pass -AdbPath or update the Android SDK path."
}
if (-not $DeviceId) {
    throw 'Set -DeviceId to the serial shown by adb devices -l.'
}

$devices = @(& $AdbPath devices -l)
$devicePattern = '^' + [regex]::Escape($DeviceId) + '\s+device(?:\s|$)'
if ($LASTEXITCODE -ne 0 -or -not ($devices | Where-Object { $_.Trim() -match $devicePattern })) {
    throw "Android target '$DeviceId' is not connected and authorized. Confirm it appears as 'device' in adb devices -l."
}

& $AdbPath -s $DeviceId reverse "tcp:$Port" "tcp:$Port"
if ($LASTEXITCODE -ne 0) {
    throw "ADB reverse failed for '$DeviceId'. Reconnect the phone and authorize USB debugging."
}

Write-Host "API and database are healthy; USB reverse is active for '$DeviceId'."
Write-Host "Phone API URL: http://127.0.0.1:$Port/api/v1"
if ($PrepareOnly) {
    exit 0
}

if (-not (Test-Path -LiteralPath $FlutterPath -PathType Leaf)) {
    throw "Flutter was not found at '$FlutterPath'. Pass -FlutterPath."
}

Push-Location $repositoryRoot
try {
    & $FlutterPath run --device-id $DeviceId "--dart-define=API_BASE_URL=http://127.0.0.1:$Port/api/v1"
    if ($LASTEXITCODE -ne 0) {
        throw "Flutter exited with code $LASTEXITCODE."
    }
} finally {
    Pop-Location
}
