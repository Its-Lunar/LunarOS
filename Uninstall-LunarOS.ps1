<#
.SYNOPSIS
    Cleanly reverts LunarOS Pack changes back to standard Windows defaults.
#>
$ErrorActionPreference = "Continue"
Write-Host "`n=== Uninstalling LunarOS Pack ===" -ForegroundColor Cyan

Stop-Process -Name "smooth" -Force -ErrorAction SilentlyContinue
Remove-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" -Name "Smooth" -ErrorAction SilentlyContinue

$SmoothCfg = Join-Path $env:LOCALAPPDATA "Smooth\config.toml"
if (Test-Path "$SmoothCfg.lunar-bak") {
    Copy-Item "$SmoothCfg.lunar-bak" $SmoothCfg -Force
    Write-Host "Restored Smooth config backup." -ForegroundColor Green
}

$wt = Get-ChildItem "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal*\LocalState\settings.json.lunar-bak" -ErrorAction SilentlyContinue | Select-Object -First 1
if ($wt) {
    Copy-Item $wt.FullName ($wt.FullName -replace '\.lunar-bak$','') -Force
    Write-Host "Restored Windows Terminal config backup." -ForegroundColor Green
}

Set-ItemProperty "HKCU:\Control Panel\Desktop" -Name "MenuShowDelay" -Value "400" -Type String -ErrorAction SilentlyContinue
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" -Name "EnableTransparency" -Value 1 -Type DWord -ErrorAction SilentlyContinue

Write-Host "Done! Restart Explorer or sign out/in to restore stock taskbar fully." -ForegroundColor Green
Write-Host "(Optional) Uninstall GlazeWM, Windhawk, or Everything via winget if no longer needed." -ForegroundColor DarkGray
