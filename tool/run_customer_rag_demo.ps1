param(
    [string]$LlamaServer,
    [string]$ModelPath
)

$ErrorActionPreference = 'Stop'
$ragRoot = Split-Path -Parent $PSScriptRoot
$ragCache = Join-Path $ragRoot '.tmp/customer-support-rag'
if (-not $LlamaServer) {
    $LlamaServer = Join-Path $ragCache 'runtime/llama-server.exe'
}
if (-not $ModelPath) {
    $ModelPath = Join-Path $ragCache 'qwen2.5-1.5b-q4.gguf'
}
if (-not (Test-Path -LiteralPath $LlamaServer -PathType Leaf) -or
    -not (Test-Path -LiteralPath $ModelPath -PathType Leaf)) {
    throw 'Missing llama-server or GGUF model. See docs/handoff/customer_support_rag_demo.md.'
}
$LlamaServer = (Resolve-Path -LiteralPath $LlamaServer).Path
$ModelPath = (Resolve-Path -LiteralPath $ModelPath).Path

$flutter = (Get-Command flutter -ErrorAction Stop).Source
$dart = Join-Path (Split-Path -Parent $flutter) 'cache/dart-sdk/bin/dart.exe'
if (-not (Test-Path -LiteralPath $dart -PathType Leaf)) {
    throw 'Run this script with the Flutter SDK bin directory on PATH.'
}
[void](New-Item -ItemType Directory -Path $ragCache -Force)
foreach ($port in 8075, 8794, 8795) {
    if (Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue) {
        throw "Port $port is in use. Stop the previous demo session and try again."
    }
}

$model = Start-Process -FilePath $LlamaServer -ArgumentList @(
    '-m', "`"$ModelPath`"", '--host', '127.0.0.1', '--port', '8795',
    '--alias', 'giaohang-rag', '--ctx-size', '2048', '--parallel', '1', '--jinja'
) -WorkingDirectory $ragRoot -WindowStyle Hidden -PassThru `
  -RedirectStandardOutput (Join-Path $ragCache 'model.stdout.log') `
  -RedirectStandardError (Join-Path $ragCache 'model.stderr.log')

$ragApi = $null
try {
    $ready = $false
    for ($attempt = 0; $attempt -lt 60; $attempt++) {
        if ($model.HasExited) { throw 'llama-server exited. See model.stderr.log.' }
        try {
            $health = Invoke-RestMethod -Uri 'http://127.0.0.1:8795/health' -TimeoutSec 2
            if ($health.status -eq 'ok') { $ready = $true; break }
        } catch {
            Start-Sleep -Seconds 1
        }
    }
    if (-not $ready) { throw 'The model did not become ready. See model.stderr.log.' }

    $ragApi = Start-Process -FilePath $dart -ArgumentList @('--disable-dart-dev', 'tool/customer_support_rag_server.dart') `
        -WorkingDirectory $ragRoot -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput (Join-Path $ragCache 'rag.stdout.log') `
        -RedirectStandardError (Join-Path $ragCache 'rag.stderr.log')

    $ready = $false
    for ($attempt = 0; $attempt -lt 10; $attempt++) {
        if ($ragApi.HasExited) { throw 'RAG service exited. See rag.stderr.log.' }
        try {
            $health = Invoke-RestMethod -Uri 'http://127.0.0.1:8794/health' -TimeoutSec 2
            if ($health.status -eq 'ok') { $ready = $true; break }
        } catch {
            Start-Sleep -Milliseconds 500
        }
    }
    if (-not $ready) { throw 'The RAG service did not become ready. See rag.stderr.log.' }

    Push-Location (Join-Path $ragRoot 'apps/customer_app')
    try {
        Write-Host 'Open http://127.0.0.1:8075 in Chrome. Sign in and choose Help.'
        & $flutter run --no-pub -d web-server --web-hostname 127.0.0.1 --web-port 8075 --dart-define=GIAOHANG_LOCAL_RAG=true
        if ($LASTEXITCODE -ne 0) { throw "Flutter exited with code $LASTEXITCODE." }
    } finally {
        Pop-Location
    }
} finally {
    foreach ($process in @($ragApi, $model)) {
        if ($process -and -not $process.HasExited) { Stop-Process -InputObject $process }
    }
}
