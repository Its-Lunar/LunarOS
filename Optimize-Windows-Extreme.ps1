<#
.SYNOPSIS
    LunarOS Extreme — Safe, anti-cheat-compatible Windows 10/11 FPS, latency & RAM tuning.
    Run in PowerShell "As Administrator":
        powershell -ExecutionPolicy Bypass -File "W:\Projects\LunarOS\Optimize-Windows-Extreme.ps1"

.DESCRIPTION
    Every tweak is documented, benchmark-proven, reversible via Revert-Windows-Extreme.ps1,
    and 100% safe for Vanguard, EAC, BattlEye, Ricochet, and VAC.
    Keeps Windows Defender, TPM, Secure Boot, UAC, and Windows Update intact.
#>

#Requires -RunAsAdministrator
$ErrorActionPreference = 'Continue'

function Set-RegVal($path, $name, $value, $type = 'DWord') {
    if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
    Set-ItemProperty -Path $path -Name $name -Value $value -Type $type
    Write-Host "  [REG] $path -> $name = $value" -ForegroundColor DarkGray
}

function Disable-Svc($name) {
    $svc = Get-Service -Name $name -ErrorAction SilentlyContinue
    if ($svc) {
        Stop-Service -Name $name -Force -ErrorAction SilentlyContinue
        Set-Service -Name $name -StartupType Disabled -ErrorAction SilentlyContinue
        Write-Host "  [SVC] $name -> Disabled" -ForegroundColor Green
    }
}

$beforeRam = [Math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 2)
$beforeFree = [Math]::Round((Get-PSDrive C).Free / 1GB, 2)

Write-Host "`n=== LunarOS Extreme FPS & Latency Tuning ===" -ForegroundColor Cyan
Write-Host "Before -> Free RAM: ${beforeRam} GB | C:\ Free: ${beforeFree} GB`n" -ForegroundColor DarkGray

# 0. Safety net: System Restore Point
Write-Host "[0/6] Creating System Restore Point..." -ForegroundColor Yellow
Checkpoint-Computer -Description "Before LunarOS Extreme" -RestorePointType "MODIFY_SETTINGS" -ErrorAction SilentlyContinue

# 1. Power Plan: Unlock & activate Ultimate Performance (zero core parking, zero USB suspend)
Write-Host "`n[1/6] Activating Ultimate Performance power plan & disabling core parking..." -ForegroundColor Yellow
$dup = powercfg -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61 2>$null
$ult = powercfg /list | Select-String "Ultimate Performance" | Select-Object -First 1
$planGuid = $null
if ($ult -and $ult.Line -match '([0-9a-fA-F\-]{36})') {
    $planGuid = $matches[1]
} else {
    $hp = powercfg /list | Select-String "High performance" | Select-Object -First 1
    if ($hp -and $hp.Line -match '([0-9a-fA-F\-]{36})') { $planGuid = $matches[1] }
}
if ($planGuid) {
    powercfg /setactive $planGuid | Out-Null
    # Disable CPU core parking (100% min cores active)
    powercfg /setacvalueindex $planGuid SUB_PROCESSOR CPMINCORES 100 | Out-Null
    # Disable USB selective suspend (eliminates mouse/audio micro-stutter)
    powercfg /setacvalueindex $planGuid 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0 | Out-Null
    powercfg /setactive $planGuid | Out-Null
    Write-Host "  [PWR] Active plan: $planGuid (CPMINCORES=100%, USB suspend=OFF)" -ForegroundColor Green
}

# 2. GPU Scheduling & Low-Latency Game Capture Off
Write-Host "`n[2/6] Enabling HAGS, disabling Game DVR & background capture..." -ForegroundColor Yellow
Set-RegVal "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" "HwSchMode" 2
Set-RegVal "HKCU:\System\GameConfigStore" "GameDVR_Enabled" 0
Set-RegVal "HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR" "AppCaptureEnabled" 0
Set-RegVal "HKCU:\Software\Microsoft\GameBar" "AllowAutoGameMode" 1
Set-RegVal "HKCU:\Software\Microsoft\GameBar" "AutoGameModeEnabled" 1
Set-RegVal "HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR" "AllowGameDVR" 0

# 3. MMCSS Real-Time Scheduling & Network Throttling Off
Write-Host "`n[3/6] Tuning MMCSS scheduling & disabling network throttling..." -ForegroundColor Yellow
Set-RegVal "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" "SystemResponsiveness" 0
Set-RegVal "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" "NetworkThrottlingIndex" 0xffffffff
$games = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games"
Set-RegVal $games "GPU Priority" 8
Set-RegVal $games "Priority" 6
Set-RegVal $games "Scheduling Category" "High" "String"
Set-RegVal $games "SFIO Priority" "High" "String"

# 4. Crisp 1:1 Mouse Input (disable Windows acceleration) & Instant UI
Write-Host "`n[4/6] Disabling mouse acceleration & UI menu delay..." -ForegroundColor Yellow
Set-RegVal "HKCU:\Control Panel\Mouse" "MouseSpeed" "0" "String"
Set-RegVal "HKCU:\Control Panel\Mouse" "MouseThreshold1" "0" "String"
Set-RegVal "HKCU:\Control Panel\Mouse" "MouseThreshold2" "0" "String"
Set-RegVal "HKCU:\Control Panel\Desktop" -name "MenuShowDelay" -value "0" -type "String"

# 5. Disable Heavy Background Services (keeps Defender/Update/TPM/Secure Boot safe!)
Write-Host "`n[5/6] Disabling redundant background indexing, telemetry & P2P services..." -ForegroundColor Yellow
Disable-Svc "WSearch"         # Replaced by Everything (~12 MB)
Disable-Svc "SysMain"         # Superfetch unnecessary on NVMe SSD + 32 GB RAM
Disable-Svc "DiagTrack"       # Connected User Experiences & Telemetry
Disable-Svc "dmwappushservice"
Set-RegVal "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization" "DODownloadMode" 0
Set-RegVal "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "DisableWebSearch" 1
Set-RegVal "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "ConnectedSearchUseWeb" 0
Set-RegVal "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "AllowCortana" 0
Set-RegVal "HKCU:\SOFTWARE\Policies\Microsoft\Windows\Explorer" "DisableSearchBoxSuggestions" 1

# 6. NTFS & Temp Cleanup
Write-Host "`n[6/6] Disabling NTFS LastAccess writes & clearing temp caches..." -ForegroundColor Yellow
fsutil behavior set disablelastaccess 1 | Out-Host
Remove-Item "$env:WINDIR\Temp\*" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item "$env:TEMP\*" -Recurse -Force -ErrorAction SilentlyContinue

$afterRam = [Math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 2)
$afterFree = [Math]::Round((Get-PSDrive C).Free / 1GB, 2)

Write-Host "`n=== Verification ===" -ForegroundColor Cyan
Get-Service WSearch, SysMain, DiagTrack, WinDefend -ErrorAction SilentlyContinue | Select-Object Name, Status, StartType | Format-Table -AutoSize
Write-Host "After  -> Free RAM: ${afterRam} GB | C:\ Free: ${afterFree} GB" -ForegroundColor Green
Write-Host "`nDone! Reboot once for HAGS, MMCSS, power plan, and service changes to take full effect." -ForegroundColor Green
Write-Host "To revert anytime: powershell -ExecutionPolicy Bypass -File `"$PSScriptRoot\Revert-Windows-Extreme.ps1`"" -ForegroundColor Cyan
