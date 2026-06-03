<#
.SYNOPSIS
    Installs ShadowFix to run at login and launches it now.
.DESCRIPTION
    Creates a shortcut in the current user's Startup folder that runs
    ShadowFix.ahk with the AutoHotkey v2 interpreter (explicitly, so an
    installed AutoHotkey v1 doesn't grab the .ahk association), then starts it.
#>

$ErrorActionPreference = 'Stop'

$scriptDir = $PSScriptRoot
$ahkScript = Join-Path $scriptDir 'ShadowFix.ahk'

if (-not (Test-Path $ahkScript)) {
    throw "Can't find ShadowFix.ahk next to this installer ($ahkScript)."
}

# Locate the AutoHotkey v2 interpreter.
$v2Candidates = @(
    (Join-Path $env:ProgramFiles 'AutoHotkey\v2\AutoHotkey64.exe'),
    (Join-Path $env:ProgramFiles 'AutoHotkey\v2\AutoHotkey32.exe'),
    (Join-Path ${env:ProgramFiles(x86)} 'AutoHotkey\v2\AutoHotkey64.exe')
)
$ahkExe = $v2Candidates | Where-Object { Test-Path $_ } | Select-Object -First 1

if (-not $ahkExe) {
    Write-Warning 'AutoHotkey v2 was not found.'
    Write-Host    'ShadowFix.ahk needs v2. Install it with:' -ForegroundColor Yellow
    Write-Host    '    winget install AutoHotkey.AutoHotkey'
    Write-Host    '(v1 and v2 install side by side.) Then re-run this script.'
    return
}

# Create / refresh the Startup shortcut.
$startup  = [Environment]::GetFolderPath('Startup')
$lnkPath  = Join-Path $startup 'ShadowFix.lnk'

$wsh = New-Object -ComObject WScript.Shell
$sc  = $wsh.CreateShortcut($lnkPath)
$sc.TargetPath       = $ahkExe
$sc.Arguments        = '"{0}"' -f $ahkScript
$sc.WorkingDirectory = $scriptDir
$sc.WindowStyle      = 7   # minimized
$sc.Description      = 'ShadowFix - keep NVIDIA Instant Replay on'
$sc.Save()
Write-Host "Installed startup shortcut: $lnkPath" -ForegroundColor Green

# Launch it now (SingleInstance Force makes this safe to repeat).
Start-Process -FilePath $ahkExe -ArgumentList ('"{0}"' -f $ahkScript)
Write-Host 'ShadowFix is running and will start automatically at login.' -ForegroundColor Green
