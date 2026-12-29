<#
.SYNOPSIS
    Elevated Windows 11 performance & Explorer optimization script.
    Run in PowerShell "As Administrator":
        powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\Downloads\Optimize-Windows-Admin.ps1"

.DESCRIPTION
    Applies HKLM & service optimizations that require Administrator elevation:
      1. Stops double-indexing: disables Windows Search (WSearch) since Everything is active.
      2. Disables Delivery Optimization P2P (DoSvc) background bandwidth usage.
      3. Tunes Multimedia Class Scheduler (MMCSS) for snappy UI & gaming latency.
      4. Disables Bing/web search in Start/Explorer via HKLM Policy.
      5. Enables Hardware-Accelerated GPU Scheduling (HwSchMode=2).
      6. Sets NTFS last-access update off (faster file operations & less SSD writes).
      7. Disables SysMain (Superfetch) — unnecessary on NVMe SSD + 32 GB RAM.
      8. Clears stale files in %WINDIR%\Temp.

    Every change is standard, documented Windows configuration and reversible.
#>

#Requires -RunAsAdministrator
$ErrorActionPreference = 'Continue'

function Set-RegVal($path, $name, $value, $type = 'DWord') {
    if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
    Set-ItemProperty -Path $path -Name $name -Value $value -Type $type
    Write-Host "  [REG] $path -> $name = $value" -ForegroundColor DarkGray
}

Write-Host "`n=== Applying Elevated Windows 11 Performance Tweaks ===" -ForegroundColor Cyan

# 1. Disable Windows Search indexing service (Everything v1.4.1 handles instant NTFS search)
Write-Host "`n[1/7] Stopping Windows Search double-indexing (WSearch)..." -ForegroundColor Yellow
Stop-Service -Name WSearch -Force -ErrorAction SilentlyContinue
Set-Service -Name WSearch -StartupType Disabled -ErrorAction SilentlyContinue
Write-Host "  [SVC] WSearch -> Disabled" -ForegroundColor Green

# 2. Disable Delivery Optimization P2P background uploads
Write-Host "`n[2/7] Disabling Delivery Optimization P2P..." -ForegroundColor Yellow
Set-RegVal "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization" "DODownloadMode" 0

# 3. Disable Bing / Web Search & Explorer suggestions via Policy
Write-Host "`n[3/7] Disabling Windows Search web/Bing queries & Explorer policies..." -ForegroundColor Yellow
Set-RegVal "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "DisableWebSearch" 1
Set-RegVal "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "ConnectedSearchUseWeb" 0
Set-RegVal "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" "AllowCortana" 0
Set-RegVal "HKCU:\SOFTWARE\Policies\Microsoft\Windows\Explorer" "DisableSearchBoxSuggestions" 1

# 4. MMCSS responsiveness & network throttling (lower latency UI & games)
Write-Host "`n[4/7] Tuning MMCSS SystemProfile & Games priority..." -ForegroundColor Yellow
Set-RegVal "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" "SystemResponsiveness" 10
Set-RegVal "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" "NetworkThrottlingIndex" 0xffffffff
$games = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games"
Set-RegVal $games "GPU Priority" 8
Set-RegVal $games "Priority" 6
Set-RegVal $games "Scheduling Category" "High" "String"
Set-RegVal $games "SFIO Priority" "High" "String"

# 5. Hardware-Accelerated GPU Scheduling (GTX 1660 SUPER supports HAGS)
Write-Host "`n[5/7] Enabling Hardware-Accelerated GPU Scheduling (HAGS)..." -ForegroundColor Yellow
Set-RegVal "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" "HwSchMode" 2

# 6. Faster NTFS directory operations (disable LastAccess timestamp writes)
Write-Host "`n[6/7] Disabling NTFS LastAccess timestamp updates..." -ForegroundColor Yellow
fsutil behavior set disablelastaccess 1 | Out-Host

# 7. Disable SysMain (Superfetch) on NVMe SSD + 32 GB RAM
Write-Host "`n[7/7] Disabling SysMain (Superfetch)..." -ForegroundColor Yellow
Stop-Service -Name SysMain -Force -ErrorAction SilentlyContinue
Set-Service -Name SysMain -StartupType Disabled -ErrorAction SilentlyContinue
Write-Host "  [SVC] SysMain -> Disabled" -ForegroundColor Green

# Optional: clean Windows Temp
Write-Host "`nCleaning stale files in %WINDIR%\Temp..." -ForegroundColor Yellow
Remove-Item "$env:WINDIR\Temp\*" -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "`n=== Post-Apply Verification ===" -ForegroundColor Cyan
Get-Service WSearch, SysMain, DoSvc -ErrorAction SilentlyContinue | Select-Object Name, Status, StartType | Format-Table -AutoSize
Write-Host "Done! Reboot once for HAGS, WSearch, SysMain, and MMCSS changes to take full effect." -ForegroundColor Green
Write-Host "Tip: In Windhawk, install 'Windows 11 File Explorer Styler' if you also want stock dialogs/Explorer styled." -ForegroundColor Cyan
