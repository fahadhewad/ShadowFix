<#
.SYNOPSIS
    Finds which NVIDIA registry value tracks the LIVE Instant Replay state.
.DESCRIPTION
    Snapshots every value under HKCU\...\ShadowPlay\NVSPCAPS, asks you to
    toggle Instant Replay, then reports which value(s) flipped. Use the result
    as REG_NAME in ShadowFix.ahk.

    Most named values in NVSPCAPS are user *preferences* and don't change when
    Instant Replay turns on/off. The live-state flag is a GUID-named value
    (e.g. {1B1D3DAA-601D-49E5-8508-81736CA28C6D}). This scanner finds it for
    you instead of relying on a hardcoded list.
#>

$subKey = 'Software\NVIDIA Corporation\Global\ShadowPlay\NVSPCAPS'

function Get-AllFlags {
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($subKey)
    if (-not $key) { throw "ShadowPlay registry key not found: HKCU\$subKey" }
    $out = [ordered]@{}
    foreach ($n in $key.GetValueNames()) {
        $v = $key.GetValue($n)
        if ($v -is [byte[]]) { $v = -join ($v | ForEach-Object { '{0:x2}' -f $_ }) }
        $out[$n] = $v
    }
    $key.Close()
    return $out
}

Write-Host 'Make sure Instant Replay is currently ON (the in-overlay indicator should be visible).'
Read-Host 'Press Enter to snapshot the current values'
$before = Get-AllFlags

Write-Host ''
Write-Host 'Now turn Instant Replay OFF (press your IR toggle hotkey, default Alt+Shift+F10,'
Write-Host 'or use the NVIDIA overlay: Alt+Z -> Instant Replay -> Turn off).'
Read-Host 'Press Enter once it is off'
$after = Get-AllFlags

Write-Host ''
Write-Host 'Values that changed when Instant Replay turned off:' -ForegroundColor Cyan
$changed = @()
foreach ($n in $before.Keys) {
    if ($before[$n] -ne $after[$n]) {
        Write-Host ("  {0}  :  {1}  ->  {2}" -f $n, $before[$n], $after[$n]) -ForegroundColor Green
        $changed += $n
    }
}

Write-Host ''
if ($changed.Count -eq 0) {
    Write-Host 'Nothing changed. Make sure you actually toggled it off, then try again.' -ForegroundColor Yellow
} elseif ($changed.Count -eq 1) {
    Write-Host ("Set REG_NAME in ShadowFix.ahk to:  `"{0}`"" -f $changed[0]) -ForegroundColor Cyan
} else {
    Write-Host 'Multiple values changed. The live-state flag is usually the GUID-named one' -ForegroundColor Yellow
    Write-Host '(matches the pattern {XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}). Try that one first.' -ForegroundColor Yellow
}
