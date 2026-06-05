#Requires AutoHotkey v2.0
#SingleInstance Force

; =============================================================================
;  ShadowFix - keep NVIDIA Instant Replay switched on
; -----------------------------------------------------------------------------
;  HDCP-protected players (Netflix, Disney+, Prime Video, ...) silently switch
;  NVIDIA Instant Replay off when they take over the screen. ShadowFix watches
;  NVIDIA's own registry flag and re-presses the Instant Replay toggle hotkey
;  whenever the flag flips to "off" - but NEVER while a browser or streaming
;  app is the focused window, because re-enabling on top of HDCP content just
;  gets blocked again. It waits until you tab away, then quietly re-enables.
;
;  Requires AutoHotkey v2. See README.md for setup and how to confirm REG_NAME.
; =============================================================================

; ---- Settings ---------------------------------------------------------------

; How often to poll the registry, in milliseconds.
CHECK_INTERVAL := 15000

; The Instant Replay toggle hotkey, exactly as set in the NVIDIA overlay
; (Alt+Z -> Settings -> Keyboard shortcuts). Default Alt+Shift+F10 => "!+{F10}".
TOGGLE_HOTKEY := "!+{F10}"

; NVIDIA's live Instant Replay flag, stored as a 4-byte REG_BINARY:
;   01 00 00 00 = on (armed and recording the ring buffer)
;   00 00 00 00 = off
;
; NOTE: NVIDIA stores this under a GUID name, not a friendly one. The other
; "ShadowPlay" / "DVR" values you'll see in NVSPCAPS are user *preferences*
; (what you've configured in the NVIDIA app), NOT live state - they stay at 1
; even when Instant Replay is actually off, which is why polling them never
; works. The GUID below is the value that actually flips with the live state.
;
; If your machine uses a different GUID, run tools\Detect-ShadowPlayValue.ps1
; - it now scans every value in NVSPCAPS and tells you which one flipped.
REG_KEY  := "HKEY_CURRENT_USER\Software\NVIDIA Corporation\Global\ShadowPlay\NVSPCAPS"
REG_NAME := "{1B1D3DAA-601D-49E5-8508-81736CA28C6D}"

; Focused processes ShadowFix must NOT re-toggle over.
; -----------------------------------------------------------------------------
; EMPTY BY DEFAULT - ShadowFix will always try to re-enable Instant Replay,
; regardless of which app is in the foreground. Add an exclusion here when you
; find a player that turns Instant Replay off (HDCP-protected content, etc.)
; and you'd rather wait until you tab away before re-enabling.
;
; Format: lower-case executable name -> true.  Matching is case-insensitive.
;
; Example (uncomment and edit to suit):
;   BLOCKED_PROCESSES := Map(
;       "chrome.exe",   true,
;       "msedge.exe",   true,
;       "firefox.exe",  true,
;       "netflix.exe",  true,
;       "wwahost.exe",  true   ; hosts the Netflix Microsoft Store app
;   )
BLOCKED_PROCESSES := Map()

; Active-window titles that should also block re-toggling.
; -----------------------------------------------------------------------------
; EMPTY BY DEFAULT. Substring match, case-insensitive. Useful when the same
; process hosts both blocked and unblocked content (e.g. a browser tab titled
; "Netflix" vs. one titled "GitHub").
;
; Example:  BLOCKED_TITLES := ["Netflix", "Disney+", "Prime Video"]
BLOCKED_TITLES := []

; Set to true to append every action to ShadowFix.log next to this script.
DEBUG := false

; -----------------------------------------------------------------------------

A_IconTip := "ShadowFix - watching NVIDIA Instant Replay"
SetTimer(CheckInstantReplay, CHECK_INTERVAL)
CheckInstantReplay()   ; run once immediately, don't wait the first interval

CheckInstantReplay(*) {
    global TOGGLE_HOTKEY, DEBUG
    raw := ReadFlag()
    if (raw = "")                ; couldn't read the value - do nothing
        return
    if !(raw ~= "^0+$")          ; any non-zero state means it's already on
        return
    if IsBlockedWindowActive() { ; off, but a protected player is focused - wait
        if DEBUG
            Log("Instant Replay off, but a blocked window is active; waiting.")
        return
    }
    Send(TOGGLE_HOTKEY)          ; off and safe to act - quietly re-enable
    if DEBUG
        Log("Instant Replay was off; sent " TOGGLE_HOTKEY " to re-enable.")
}

ReadFlag() {
    global REG_KEY, REG_NAME
    try
        return RegRead(REG_KEY, REG_NAME)  ; REG_BINARY -> hex string e.g. "01000000"
    catch
        return ""
}

IsBlockedWindowActive() {
    global BLOCKED_PROCESSES, BLOCKED_TITLES
    try {
        proc  := StrLower(WinGetProcessName("A"))
        title := StrLower(WinGetTitle("A"))
    } catch {
        return true              ; can't identify the window - err on the safe side
    }
    if BLOCKED_PROCESSES.Has(proc)
        return true
    for i, needle in BLOCKED_TITLES
        if InStr(title, StrLower(needle))
            return true
    return false
}

Log(message) {
    try FileAppend(FormatTime(A_Now, "yyyy-MM-dd HH:mm:ss") "  " message "`n", A_ScriptDir "\ShadowFix.log")
}
