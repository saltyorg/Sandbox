# Installs RustDesk, or updates it when it is older than $Version, and connects it to your server.
# The last line it prints is the RustDesk ID. Safe to run every day.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Version = '@@VERSION@@'
$Options = [ordered]@{
    'custom-rendezvous-server' = '@@ID_SERVER@@'
    'relay-server'             = '@@RELAY_SERVER@@'
    'key'                      = '@@KEY@@'
}
$exe = "$env:ProgramFiles\RustDesk\RustDesk.exe"

function Get-RDVersion {
    if (Test-Path $exe) {
        $m = [regex]::Match([string](Get-Item $exe).VersionInfo.ProductVersion, '\d+\.\d+\.\d+')
        if ($m.Success) { return [version]$m.Value }
    }
    return [version]'0.0.0'
}
function Wait-RDService([int]$Seconds) {
    $end = (Get-Date).AddSeconds($Seconds)
    while ((Get-Date) -lt $end) {
        $s = Get-Service RustDesk -ErrorAction SilentlyContinue
        if ($s -and $s.Status -eq 'Running') { return $true }
        if ($s) { Start-Service RustDesk -ErrorAction SilentlyContinue }
        Start-Sleep -Seconds 3
    }
    return $false
}

try {
    $before = Get-RDVersion
    if ($before -lt [version]$Version) {
        if ([Environment]::Is64BitOperatingSystem) {
            $file = "rustdesk-$Version-x86_64.exe"
            $hash = '@@SHA256_X86_64@@'
        } else {
            $file = "rustdesk-$Version-x86-sciter.exe"
            $hash = '@@SHA256_X86@@'
        }
        $dir = Join-Path $env:ProgramData 'TacticalRMM\rustdesk'
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        $setup = Join-Path $dir $file
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/rustdesk/rustdesk/releases/download/$Version/$file" -OutFile $setup
        if ((Get-FileHash $setup -Algorithm SHA256).Hash -ne $hash) {
            Remove-Item $setup -Force
            throw 'The downloaded installer does not match the published checksum.'
        }
        Start-Process $setup -ArgumentList '--silent-install printer=0'
        $end = (Get-Date).AddSeconds(150)
        while ((Get-RDVersion) -lt [version]$Version -and (Get-Date) -lt $end) { Start-Sleep -Seconds 3 }
        if ((Get-RDVersion) -lt [version]$Version) { throw "RustDesk is still $(Get-RDVersion) after the installer ran." }
        Start-Sleep -Seconds 8
        Remove-Item $setup -Force -ErrorAction SilentlyContinue
    }

    if (-not (Wait-RDService 15)) {
        # No service: it was never created, or RustDesk was stopped from its own menu.
        Start-Process $exe -ArgumentList '--install-service'
        if (-not (Wait-RDService 45)) { throw 'The RustDesk service is not running.' }
        Start-Sleep -Seconds 3
    }

    foreach ($name in $Options.Keys) {
        if ((& $exe --option $name | Out-String).Trim() -ne $Options[$name]) {
            & $exe --option $name $Options[$name] | Out-Null
            if ((& $exe --option $name | Out-String).Trim() -ne $Options[$name]) { throw "Could not set the RustDesk option $name." }
        }
    }
    Write-Output "RustDesk $(Get-RDVersion) is running (was $before)."

    $end = (Get-Date).AddSeconds(60)
    do {
        $m = [regex]::Match((& $exe --get-id | Out-String), '(?m)^\s*(\d{6,12})\s*$')
        if ($m.Success) { Write-Output $m.Groups[1].Value; exit 0 }
        Start-Sleep -Seconds 5
    } while ((Get-Date) -lt $end)
    throw 'RustDesk is running, but has no ID yet.'
} catch {
    # Tactical RMM only saves the ID when there is no error output
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
}
