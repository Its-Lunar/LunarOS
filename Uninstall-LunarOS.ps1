# Reverts LunarOS changes and restores saved backups.
$ErrorActionPreference = "Continue"

Stop-Process -Name "smooth" -Force -ErrorAction SilentlyContinue
Remove-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" -Name "Smooth" -ErrorAction SilentlyContinue

$SmoothCfg = Join-Path $env:LOCALAPPDATA "Smooth\config.toml"
if (Test-Path "$SmoothCfg.lunar-bak") {
    Copy-Item "$SmoothCfg.lunar-bak" $SmoothCfg -Force
    Write-Host "restored smooth config"
}

$wt = Get-ChildItem "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal*\LocalState\settings.json.lunar-bak" -ErrorAction SilentlyContinue | Select-Object -First 1
if ($wt) {
    Copy-Item $wt.FullName ($wt.FullName -replace '\.lunar-bak$','') -Force
    Write-Host "restored windows terminal config"
}

Set-ItemProperty "HKCU:\Control Panel\Desktop" -Name "MenuShowDelay" -Value "400" -Type String -ErrorAction SilentlyContinue
Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" -Name "EnableTransparency" -Value 1 -Type DWord -ErrorAction SilentlyContinue
Write-Host "done. sign out and back in if the stock taskbar doesn't reappear right away."
