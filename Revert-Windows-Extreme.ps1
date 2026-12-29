<#
.SYNOPSIS
    Reverts LunarOS Extreme tweaks back to standard Windows defaults.
    Run in PowerShell "As Administrator".
#>
#Requires -RunAsAdministrator
$ErrorActionPreference = 'Continue'

Write-Host "`n=== Reverting LunarOS Extreme Tweaks ===" -ForegroundColor Cyan

# Restore Balanced power plan
$bal = powercfg /list | Select-String "Balanced" | Select-Object -First 1
if ($bal -and $bal.Line -match '([0-9a-fA-F\-]{36})') {
    powercfg /setactive $matches[1] | Out-Null
    Write-Host "  [PWR] Restored Balanced power plan." -ForegroundColor Green
}

# Re-enable services
foreach ($s in @("WSearch", "SysMain", "DiagTrack")) {
    Set-Service -Name $s -StartupType Automatic -ErrorAction SilentlyContinue
    Start-Service -Name $s -ErrorAction SilentlyContinue
    Write-Host "  [SVC] $s -> Automatic" -ForegroundColor Green
}

# Restore MMCSS defaults
Set-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" -Name "SystemResponsiveness" -Value 20 -Type DWord -ErrorAction SilentlyContinue
Set-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" -Name "NetworkThrottlingIndex" -Value 10 -Type DWord -ErrorAction SilentlyContinue

# Restore NTFS LastAccess default
fsutil behavior set disablelastaccess 2 | Out-Host

# Restore GameDVR & MenuShowDelay
Set-ItemProperty "HKCU:\System\GameConfigStore" -Name "GameDVR_Enabled" -Value 1 -Type DWord -ErrorAction SilentlyContinue
Set-ItemProperty "HKCU:\Control Panel\Desktop" -Name "MenuShowDelay" -Value "400" -Type String -ErrorAction SilentlyContinue

Write-Host "`nReverted cleanly! Reboot once to finish restoring defaults." -ForegroundColor Green
