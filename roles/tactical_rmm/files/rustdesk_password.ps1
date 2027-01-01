# Sets the RustDesk password and prints it, so Tactical RMM can save it.
# Uses the password Tactical RMM already has for this computer, or a new random one.
# The RustDesk service has to run: versions after 1.4.6 refuse the password when it is stopped.
$exe = "$env:ProgramFiles\RustDesk\RustDesk.exe"
$password = $env:RUSTDESK_PASSWORD
if ([string]::IsNullOrWhiteSpace($password)) {
    $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789'
    $bytes = New-Object byte[] 16
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $password = -join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] })
}
$end = (Get-Date).AddSeconds(60)
do {
    if ((Test-Path $exe) -and (Get-Service RustDesk -ErrorAction SilentlyContinue).Status -eq 'Running') {
        if ((& $exe --password $password | Out-String) -match 'Done!') {
            Write-Output $password
            exit 0
        }
    }
    Start-Sleep -Seconds 5
} while ((Get-Date) -lt $end)
[Console]::Error.WriteLine('RustDesk is not running or did not accept the password. Tactical RMM tries again tomorrow.')
exit 1
