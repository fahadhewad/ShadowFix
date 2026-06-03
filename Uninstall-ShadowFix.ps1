<#
.SYNOPSIS
    Removes the ShadowFix startup shortcut and stops any running instance.
#>

$ErrorActionPreference = 'Stop'

$startup = [Environment]::GetFolderPath('Startup')
$lnkPath = Join-Path $startup 'ShadowFix.lnk'

if (Test-Path $lnkPath) {
    Remove-Item $lnkPath -Force
    Write-Host "Removed startup shortcut: $lnkPath" -ForegroundColor Green
} else {
    Write-Host 'No startup shortcut found.'
}

# Stop any AutoHotkey process running ShadowFix.ahk.
try {
    $procs = Get-CimInstance Win32_Process -Filter "Name like 'AutoHotkey%'" |
        Where-Object { $_.CommandLine -like '*ShadowFix.ahk*' }
    foreach ($p in $procs) {
        Stop-Process -Id $p.ProcessId -Force
        Write-Host "Stopped ShadowFix (PID $($p.ProcessId))." -ForegroundColor Green
    }
    if (-not $procs) { Write-Host 'No running ShadowFix process found.' }
} catch {
    Write-Warning "Couldn't check for a running instance: $($_.Exception.Message)"
}
