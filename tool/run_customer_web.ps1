[CmdletBinding()]
param(
    [ValidateSet('chrome', 'edge')]
    [string]$Browser = 'chrome',

    [ValidateRange(0, 65535)]
    [int]$Port = 0,

    [string]$LanAddress
)

$ErrorActionPreference = 'Stop'
$tileHost = 'tile.openstreetmap.org'
$flutterArgs = @('run', '-d', $Browser)
if ($LanAddress) {
    $localAddress = Get-NetIPAddress -AddressFamily IPv4 -IPAddress $LanAddress -ErrorAction SilentlyContinue
    if (-not $localAddress -or $LanAddress -like '127.*') {
        throw 'LanAddress must be the IPv4 address of a local network adapter.'
    }
    if ($Port -eq 0) { $Port = 8080 }
    $flutterArgs += "--web-hostname=$LanAddress"
    Write-Host "Open http://${LanAddress}:$Port/ on the computer and phone."
}
if ($Port -ne 0) {
    $flutterArgs += "--web-port=$Port"
}

try {
    [void][System.Net.Dns]::GetHostAddresses($tileHost)
} catch {
    $lookup = Invoke-RestMethod -Uri "https://dns.google/resolve?name=$tileHost&type=A" -TimeoutSec 8
    $mobileTileAddress = $null
    if ($lookup.Status -eq 0) {
        foreach ($record in $lookup.Answer) {
            $parsed = $null
            if ($record.type -eq 1 -and
                [System.Net.IPAddress]::TryParse([string]$record.data, [ref]$parsed) -and
                $parsed.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork) {
                $mobileTileAddress = $parsed.IPAddressToString
                break
            }
        }
    }
    if (-not $mobileTileAddress) {
        throw "Cannot resolve $tileHost through the system or Google Public DNS."
    }
    $flutterArgs += "--web-browser-flag=--host-resolver-rules=MAP $tileHost $mobileTileAddress"
    Write-Host "Using Google Public DNS for $tileHost in this browser session."
}

Push-Location -LiteralPath (Join-Path $PSScriptRoot '../apps/customer_app')
try {
    & flutter @flutterArgs
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
