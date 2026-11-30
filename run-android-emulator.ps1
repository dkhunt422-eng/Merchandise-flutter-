param(
    [ValidateRange(1, 65535)]
    [int]$Port = 8000,
    [string]$DeviceId,
    [string]$AdbPath,
    [string]$FlutterPath = 'flutter'
)

$ErrorActionPreference = 'Stop'

function Resolve-AdbExecutable {
    param([string]$RequestedPath)

    if ($RequestedPath) {
        if (-not (Test-Path -LiteralPath $RequestedPath -PathType Leaf)) {
            throw "ADB was not found at '$RequestedPath'. Pass the path to platform-tools\adb.exe with -AdbPath."
        }
        return (Resolve-Path -LiteralPath $RequestedPath).Path
    }

    $command = Get-Command adb -ErrorAction SilentlyContinue
    if ($command) {
        return $command.Source
    }

    $sdkRoots = @($env:ANDROID_SDK_ROOT, $env:ANDROID_HOME)
    if ($env:LOCALAPPDATA) {
        $sdkRoots += Join-Path $env:LOCALAPPDATA 'Android\Sdk'
    }

    foreach ($sdkRoot in $sdkRoots | Where-Object { $_ } | Select-Object -Unique) {
        $candidate = Join-Path $sdkRoot 'platform-tools\adb.exe'
        if (Test-Path -LiteralPath $candidate -PathType Leaf) {
            return (Resolve-Path -LiteralPath $candidate).Path
        }
    }

    throw 'ADB was not found. Add platform-tools to PATH, set ANDROID_SDK_ROOT, or pass -AdbPath.'
}

function Resolve-FlutterExecutable {
    param([string]$RequestedPath)

    if (Test-Path -LiteralPath $RequestedPath -PathType Leaf) {
        return (Resolve-Path -LiteralPath $RequestedPath).Path
    }

    $command = Get-Command $RequestedPath -ErrorAction SilentlyContinue
    if ($command) {
        return $command.Source
    }

    throw "Flutter was not found at '$RequestedPath'. Add Flutter to PATH or pass its flutter.bat path with -FlutterPath."
}

$adbExecutable = Resolve-AdbExecutable -RequestedPath $AdbPath
$flutterExecutable = Resolve-FlutterExecutable -RequestedPath $FlutterPath
$deviceLines = @(& $adbExecutable devices)
if ($LASTEXITCODE -ne 0) {
    throw 'ADB could not list Android devices. Check the Android SDK installation.'
}

$connectedDevices = @(
    $deviceLines |
        Select-Object -Skip 1 |
        Where-Object { $_ -match '^\S+\s+device$' } |
        ForEach-Object { ($_ -split '\s+')[0] }
)

if ($DeviceId) {
    if ($connectedDevices -notcontains $DeviceId) {
        throw "Android target '$DeviceId' is not connected and authorized. Run 'adb devices -l' and authorize the emulator."
    }
} elseif ($connectedDevices.Count -eq 1) {
    $DeviceId = $connectedDevices[0]
} elseif ($connectedDevices.Count -eq 0) {
    throw "No authorized Android emulator/device is connected. In Android Studio, open Tools > Device Manager and start an AVD; if none is available, create one and install a system image. Then confirm 'adb devices -l' lists it as 'device' and run this helper again."
} else {
    throw "More than one Android target is connected. Choose one with -DeviceId. Available targets: $($connectedDevices -join ', ')"
}

$healthUri = "http://127.0.0.1:$Port/api/v1/health"
try {
    $health = Invoke-RestMethod -Uri $healthUri -TimeoutSec 5
} catch {
    throw "Laravel did not answer at $healthUri. Start it with backend\start-dev-server.ps1 and keep that terminal open."
}

if ($health.data.status -ne 'ok' -or $health.data.database -ne 'ok') {
    throw "Laravel is reachable at $healthUri, but its database is not ready. Check backend/.env and the Laravel server output."
}

& $adbExecutable -s $DeviceId reverse "tcp:$Port" "tcp:$Port"
if ($LASTEXITCODE -ne 0) {
    throw "ADB could not forward port $Port to '$DeviceId'. Restart the emulator or reconnect the ADB target."
}

Write-Host "Using ADB reverse for '$DeviceId'; API health and database are ready."
Write-Host 'Starting Flutter with the Android device loopback API URL.'
Push-Location $PSScriptRoot
try {
    & $flutterExecutable run --device-id $DeviceId "--dart-define=API_BASE_URL=http://127.0.0.1:$Port/api/v1"
    if ($LASTEXITCODE -ne 0) {
        throw "Flutter exited with code $LASTEXITCODE."
    }
} finally {
    Pop-Location
}
