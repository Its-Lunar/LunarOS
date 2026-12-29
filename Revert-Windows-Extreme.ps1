#Requires -RunAsAdministrator
# Undoes Optimize-Windows-Extreme.ps1.
$ErrorActionPreference = 'Continue'

$bal = powercfg /list | Select-String "Balanced" | Select-Object -First 1
if ($bal -and $bal.Line -match '([0-9a-fA-F\-]{36})') {
    powercfg /setactive $matches[1] | Out-Null
    Write-Host "restored Balanced power plan"
}

foreach ($s in @("WSearch", "SysMain", "DiagTrack")) {
    Set-Service -Name $s -StartupType Automatic -ErrorAction SilentlyContinue
    Start-Service -Name $s -ErrorAction SilentlyContinue
    Write-Host "re-enabled $s"
}

Set-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" -Name "SystemResponsiveness" -Value 20 -Type DWord -ErrorAction SilentlyContinue
Set-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" -Name "NetworkThrottlingIndex" -Value 10 -Type DWord -ErrorAction SilentlyContinue
fsutil behavior set disablelastaccess 2 | Out-Host
Set-ItemProperty "HKCU:\System\GameConfigStore" -Name "GameDVR_Enabled" -Value 1 -Type DWord -ErrorAction SilentlyContinue
Set-ItemProperty "HKCU:\Control Panel\Desktop" -Name "MenuShowDelay" -Value "400" -Type String -ErrorAction SilentlyContinue

Write-Host "done. reboot once to finish reverting."
