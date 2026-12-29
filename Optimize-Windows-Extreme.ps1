#Requires -RunAsAdministrator
# Tuned for FPS and low latency without touching Defender, TPM, Secure Boot, or Windows Update.
# Revert with Revert-Windows-Extreme.ps1.
$ErrorActionPreference = 'Continue'

function Set-Reg($path, $name, $value, $type = 'DWord') {
    if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
    Set-ItemProperty -Path $path -Name $name -Value $value -Type $type -ErrorAction SilentlyContinue
}

function Disable-Svc($name) {
    $svc = Get-Service -Name $name -ErrorAction SilentlyContinue
    if ($svc) {
        Stop-Service -Name $name -Force -ErrorAction SilentlyContinue
        Set-Service -Name $name -StartupType Disabled -ErrorAction SilentlyContinue
        Write-Host "  disabled $name"
    }
}

$beforeRam = [Math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 2)
$beforeFree = [Math]::Round((Get-PSDrive C).Free / 1GB, 2)
Write-Host "before: $beforeRam GB free RAM, $beforeFree GB free on C:\"

Write-Host "creating restore point..."
Checkpoint-Computer -Description "Before LunarOS Extreme" -RestorePointType "MODIFY_SETTINGS" -ErrorAction SilentlyContinue

Write-Host "setting power plan..."
powercfg -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61 2>$null | Out-Null
$ult = powercfg /list | Select-String "Ultimate Performance" | Select-Object -First 1
$plan = if ($ult -and $ult.Line -match '([0-9a-fA-F\-]{36})') {
    $matches[1]
} else {
    $hp = powercfg /list | Select-String "High performance" | Select-Object -First 1
    if ($hp -and $hp.Line -match '([0-9a-fA-F\-]{36})') { $matches[1] } else { $null }
}
if ($plan) {
    # keep all cores unparked and stop USB selective suspend from hitching mice/audio
    powercfg /setacvalueindex $plan SUB_PROCESSOR CPMINCORES 100 | Out-Null
    powercfg /setacvalueindex $plan 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0 | Out-Null
    powercfg /setactive $plan | Out-Null
    Write-Host "  active plan: $plan"
}

Write-Host "turning on HAGS and turning off Game DVR..."
Set-Reg "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" "HwSchMode" 2
Set-Reg "HKCU:\System\GameConfigStore" "GameDVR_Enabled" 0
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR" "AppCaptureEnabled" 0
Set-Reg "HKCU:\Software\Microsoft\GameBar" "AllowAutoGameMode" 1
Set-Reg "HKCU:\Software\GameBar" "AutoGameModeEnabled" 1
Set-Reg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR" "AllowGameDVR" 0

Write-Host "tuning MMCSS scheduling..."
Set-Reg "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" "SystemResponsiveness" 0
Set-Reg "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" "NetworkThrottlingIndex" 0xffffffff
$games = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games"
Set-Reg $games "GPU Priority" 8
Set-Reg $games "Priority" 6
Set-Reg $games "Scheduling Category" "High" "String"
Set-Reg $games "SFIO Priority" "High" "String"

Write-Host "turning off mouse accel and menu delay..."
Set-Reg "HKCU:\Control Panel\Mouse" "MouseSpeed" "0" "String"
Set-Reg "HKCU:\Control Panel\Mouse" "MouseThreshold1" "0" "String"
Set-Reg "HKCU:\Control Panel\Mouse" "MouseThreshold2" "0" "String"
Set-Reg "HKCU:\Control Panel\Desktop" "MenuShowDelay" "0" "String"

Write-Host "disabling redundant background services..."
Disable-Svc "WSearch"
Disable-Svc "SysMain"
Disable-Svc "DiagTrack"
Disable-Svc "dmwappushservice"
Set-Reg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization" "DODownloadMode" 0
Set-Reg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "DisableWebSearch" 1
Set-Reg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "ConnectedSearchUseWeb" 0
Set-Reg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "AllowCortana" 0
Set-Reg "HKCU:\SOFTWARE\Policies\Microsoft\Windows\Explorer" "DisableSearchBoxSuggestions" 1

Write-Host "turning off NTFS LastAccess updates and clearing temp..."
fsutil behavior set disablelastaccess 1 | Out-Host
Remove-Item "$env:WINDIR\Temp\*" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item "$env:TEMP\*" -Recurse -Force -ErrorAction SilentlyContinue

$afterRam = [Math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 2)
$afterFree = [Math]::Round((Get-PSDrive C).Free / 1GB, 2)
Write-Host ""
Get-Service WSearch, SysMain, DiagTrack, WinDefend -ErrorAction SilentlyContinue | Select-Object Name, Status, StartType | Format-Table -AutoSize
Write-Host "after: $afterRam GB free RAM, $afterFree GB free on C:\"
Write-Host "reboot once so HAGS, MMCSS, and service changes fully kick in."
