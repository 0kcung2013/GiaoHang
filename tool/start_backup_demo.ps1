# Run this in an interactive PowerShell window on the Windows demo machine.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$runtime = Join-Path $env:LOCALAPPDATA 'GiaoHangBackup'
$directory = Join-Path $runtime 'archives'
$python = Join-Path $runtime 'venv/Scripts/python.exe'
$pgBin = Join-Path $runtime 'pgsql/bin'
if (Test-Path (Join-Path $pgBin 'pg_dump.exe')) { $env:PATH = "$pgBin;$env:PATH" }
Get-Command pg_dump,pg_restore -ErrorAction Stop | Out-Null
if (!(Test-Path $python)) {
    python -m venv (Join-Path $runtime 'venv')
    if ($LASTEXITCODE -ne 0) { throw 'Python venv setup failed.' }
    & $python -m pip install 'psycopg[binary]==3.3.9'
    if ($LASTEXITCODE -ne 0) { throw 'Python dependency setup failed.' }
}
New-Item -ItemType Directory -Force -Path $directory | Out-Null
$sid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
& icacls $directory /inheritance:r /grant:r "*${sid}:(OI)(CI)F" | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Could not secure the archive directory.' }
$ref = (Get-Content (Join-Path $root 'supabase/.temp/project-ref') -Raw).Trim()
$pooler = [uri](Get-Content (Join-Path $root 'supabase/.temp/pooler-url') -Raw).Trim()
$env:PGHOST = $pooler.Host
$env:PGPORT = '5432'
$env:PGDATABASE = 'postgres'
$env:PGUSER = "postgres.$ref"
$env:PGSSLMODE = 'verify-full'
if (!$env:PGSSLROOTCERT) {
    $env:PGSSLROOTCERT = Join-Path $PSScriptRoot 'supabase-backup-ca.pem'
}
$env:PGCONNECT_TIMEOUT = '15'
$env:BACKUP_DIRECTORY = $directory
$secret = Read-Host "Database password for $ref" -AsSecureString
if (!$secret.Length) { throw 'Database password is required.' }
try {
    $env:PGPASSWORD = [System.Net.NetworkCredential]::new('', $secret).Password
    & $python -c "import psycopg; c=psycopg.connect(); c.execute('select id from private.manual_backup_jobs limit 0'); c.close()"
    if ($LASTEXITCODE -ne 0) { throw 'Database connection failed. Check password, session pooler access and TLS certificate.' }
    Write-Host "Worker ready. Archives: $directory. Press Ctrl+C to stop."
    while ($true) {
        & $python (Join-Path $PSScriptRoot 'manual_backup_worker.py')
        if ($LASTEXITCODE -ne 0) { Write-Warning 'Worker failed. See the error above.' }
        Start-Sleep -Seconds 5
    }
} finally {
    Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
    $secret.Dispose()
}
