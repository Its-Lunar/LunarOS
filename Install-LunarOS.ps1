<#
.SYNOPSIS
    One-click portable installer for LunarOS Pack on any Windows 10/11 PC.
.PARAMETER Profile
    Lite (low-end PCs, ~20-25 MB RAM, wallpaper glass, calm motion) or
    Full (desktop/gaming PCs, Apple Liquid Glass, Argus, Files, GlazeWM, Everything).
.PARAMETER DryRun
    Preview every action without modifying anything.
#>
param(
    [ValidateSet("Lite", "Balanced", "Full", "Gamer")]
    [string]$Profile = "Lite",
    [switch]$DryRun
)

$ErrorActionPreference = "Continue"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

Write-Host "`n=== LunarOS Pack Installer ($Profile profile) ===" -ForegroundColor Cyan
if ($DryRun) { Write-Host "[DRY RUN] No changes will be made.`n" -ForegroundColor Yellow }

$ramGB = [Math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 1)
Write-Host "Detected RAM: $ramGB GB | Admin: $IsAdmin" -ForegroundColor DarkGray
if ($ramGB -le 8 -and $Profile -eq "Full") {
    Write-Host "Tip: For <=8 GB RAM PCs, '-Profile Lite' runs noticeably faster!" -ForegroundColor Yellow
}

# 1. Optional System Restore Point if elevated
if ($IsAdmin -and -not $DryRun) {
    Write-Host "[1/6] Creating System Restore Point..." -ForegroundColor Yellow
    Checkpoint-Computer -Description "Before LunarOS ($Profile)" -RestorePointType "MODIFY_SETTINGS" -ErrorAction SilentlyContinue
}

# 2. Install Smooth portable binary
$InstallDir = Join-Path $env:LOCALAPPDATA "LunarOS"
$SmoothSrc = Join-Path $Root "bin\smooth.exe"
$SmoothDst = Join-Path $InstallDir "smooth.exe"
$SmoothCfgDir = Join-Path $env:LOCALAPPDATA "Smooth"
$SmoothCfg = Join-Path $SmoothCfgDir "config.toml"
$PresetFile = switch ($Profile) {
    "Lite"  { "configs\smooth-lite.toml" }
    "Gamer" { "configs\smooth-gamer.toml" }
    default { "configs\smooth-full.toml" }
}
$PresetSrc = Join-Path $Root $PresetFile

Write-Host "[2/6] Installing Smooth ($Profile) -> $SmoothDst" -ForegroundColor Yellow
if (-not $DryRun) {
    New-Item -ItemType Directory -Force -Path $InstallDir, $SmoothCfgDir | Out-Null
    Stop-Process -Name "smooth" -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 300
    if (Test-Path $SmoothSrc) { Copy-Item $SmoothSrc $SmoothDst -Force }
    if (Test-Path $SmoothCfg) { Copy-Item $SmoothCfg "$SmoothCfg.lunar-bak" -Force }
    if (Test-Path $PresetSrc) { Copy-Item $PresetSrc $SmoothCfg -Force }
    Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" -Name "Smooth" -Value "`"$SmoothDst`"" -Type String
}

# 3. Safe universal performance tweaks (HKCU — zero admin needed, reversible)
Write-Host "[3/6] Applying safe reversible HKCU responsiveness tweaks..." -ForegroundColor Yellow
if (-not $DryRun) {
    Set-ItemProperty "HKCU:\Control Panel\Desktop" -Name "MenuShowDelay" -Value "0" -Type String -ErrorAction SilentlyContinue
    Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" -Name "AppsUseLightTheme" -Value 0 -Type DWord -ErrorAction SilentlyContinue
    Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" -Name "SystemUsesLightTheme" -Value 0 -Type DWord -ErrorAction SilentlyContinue
    Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" -Name "EnableTransparency" -Value $(if ($Profile -eq "Lite") { 0 } else { 1 }) -Type DWord -ErrorAction SilentlyContinue
    New-Item "HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo" -Force -ErrorAction SilentlyContinue | Out-Null
    Set-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo" -Name "Enabled" -Value 0 -Type DWord -ErrorAction SilentlyContinue
    Remove-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" -Name "OneDrive" -ErrorAction SilentlyContinue
}

# 4. Install companion tools via winget
Write-Host "[4/6] Installing companion tools via winget..." -ForegroundColor Yellow
if (Get-Command winget -ErrorAction SilentlyContinue) {
    $pkgs = @("voidtools.Everything")
    if ($Profile -eq "Full" -or $Profile -eq "Gamer") {
        $pkgs += @("glzr-io.glazewm", "RamenSoftware.Windhawk")
    }
    foreach ($p in $pkgs) {
        Write-Host "  -> $p" -ForegroundColor DarkGray
        if (-not $DryRun) {
            winget install --id $p --exact --accept-package-agreements --accept-source-agreements --silent | Out-Null
        }
    }
} else {
    Write-Host "  winget not found — skipping optional companion installs." -ForegroundColor DarkGray
}

# 5. Copy GlazeWM config (Full/Gamer) & Windows Terminal theme (Balanced/Full/Gamer)
if ($Profile -eq "Full" -or $Profile -eq "Balanced" -or $Profile -eq "Gamer") {
    Write-Host "[5/6] Installing $(if ($Profile -eq 'Full' -or $Profile -eq 'Gamer') { 'GlazeWM & ' } else { '' })Windows Terminal Lunar Glass theme..." -ForegroundColor Yellow
    if (-not $DryRun) {
        if ($Profile -eq "Full" -or $Profile -eq "Gamer") {
            $glazeDir = Join-Path $env:USERPROFILE ".glzr\glazewm"
            New-Item -ItemType Directory -Force -Path $glazeDir | Out-Null
            $glazeSrc = Join-Path $Root "configs\glazewm.yaml"
            if (Test-Path $glazeSrc) { Copy-Item $glazeSrc (Join-Path $glazeDir "config.yaml") -Force }
        }

        $wt = Get-ChildItem "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal*\LocalState\settings.json" -ErrorAction SilentlyContinue | Select-Object -First 1
        $schemeSrc = Join-Path $Root "configs\terminal-lunar-glass.json"
        if ($wt -and (Test-Path $schemeSrc)) {
            Copy-Item $wt.FullName "$($wt.FullName).lunar-bak" -Force
            $j = Get-Content $wt.FullName -Raw | ConvertFrom-Json
            $scheme = Get-Content $schemeSrc -Raw | ConvertFrom-Json
            $others = @($j.schemes | Where-Object { $_.name -ne "Lunar Glass" })
            $j.schemes = $others + $scheme
            $j.profiles.defaults | Add-Member -NotePropertyName "colorScheme" -NotePropertyValue "Lunar Glass" -Force
            $j.profiles.defaults | Add-Member -NotePropertyName "useAcrylic" -NotePropertyValue $true -Force
            $j.profiles.defaults | Add-Member -NotePropertyName "opacity" -NotePropertyValue 58 -Force
            $j | ConvertTo-Json -Depth 12 | Set-Content $wt.FullName -Encoding UTF8
        }
    }
} else {
    Write-Host "[5/6] Lite profile: skipping GlazeWM / acrylic Terminal to save RAM & GPU." -ForegroundColor DarkGray
}

# 6. Launch Smooth detached
Write-Host "[6/6] Launching Smooth..." -ForegroundColor Yellow
if (-not $DryRun -and (Test-Path $SmoothDst)) {
    Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = "`"$SmoothDst`"" } | Out-Null
}

Write-Host "`nDone! Run '.\tools\os-ctl.ps1 -Action status' anytime to inspect RAM/CPU/GPU." -ForegroundColor Green
if ($IsAdmin -and -not $DryRun -and (Test-Path (Join-Path $Root "Optimize-Windows-Admin.ps1"))) {
    Write-Host "Tip: Run '.\Optimize-Windows-Admin.ps1' as Admin for WSearch/SysMain/HAGS/MMCSS gains." -ForegroundColor Cyan
}
