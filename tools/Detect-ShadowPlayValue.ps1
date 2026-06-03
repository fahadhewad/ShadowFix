<#
.SYNOPSIS
    Finds which NVIDIA registry value tracks Instant Replay on/off.
.DESCRIPTION
    Snapshots NVIDIA's ShadowPlay flags, asks you to toggle Instant Replay off,
    then reports which value(s) changed. Use the result as REG_NAME in
    ShadowFix.ahk. Run this interactively in a PowerShell window.
#>

$subKey = 'Software\NVIDIA Corporation\Global\ShadowPlay\NVSPCAPS'
$names  = @(
    'IsShadowPlayEnabled', 'IsShadowPlayEnabledUser',
    'DwmEnabled', 'DwmEnabledUser', 'DwmDvrEnabledV1',
    'RecEnabled', 'HLEnabled'
)

function Get-Flags {
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($subKey)
    if (-not $key) { throw "ShadowPlay registry key not found: HKCU\$subKey" }
    $out = [ordered]@{}
    foreach ($n in $names) {
        $v = $key.GetValue($n)
        if ($v -is [byte[]]) { $v = [BitConverter]::ToInt32($v, 0) }
        $out[$n] = $v
    }
    $key.Close()
    return $out
}

Write-Host 'Make sure Instant Replay is currently ON.'
Read-Host 'Press Enter to snapshot the current values'
$before = Get-Flags

Write-Host ''
Write-Host 'Now turn Instant Replay OFF (open the overlay with Alt+Z, or press your'
Write-Host 'Instant Replay toggle hotkey such as Alt+Shift+F10).'
Read-Host 'Press Enter once it is off'
$after = Get-Flags

Write-Host ''
Write-Host 'Values that changed when Instant Replay turned off:' -ForegroundColor Cyan
$changed = @()
foreach ($n in $names) {
    if ($before[$n] -ne $after[$n]) {
        Write-Host ("  {0}: {1} -> {2}" -f $n, $before[$n], $after[$n]) -ForegroundColor Green
        $changed += $n
    }
}

Write-Host ''
if ($changed.Count -eq 0) {
    Write-Host 'Nothing changed. Make sure you actually toggled it off, then try again.' -ForegroundColor Yellow
} else {
    Write-Host ("Set REG_NAME in ShadowFix.ahk to:  {0}" -f $changed[0]) -ForegroundColor Cyan
}
