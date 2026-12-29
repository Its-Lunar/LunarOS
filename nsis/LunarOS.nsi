!include "MUI2.nsh"

Name "LunarOS"
OutFile "..\LunarOS-Installer.exe"
InstallDir "$LOCALAPPDATA\LunarOS"
RequestExecutionLevel user
Unicode true

!define MUI_ABORTWARNING
!define MUI_HEADERIMAGE
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_FUNCTION LaunchCenter
!define MUI_FINISHPAGE_RUN_TEXT "Open LunarOS Command Center"

Function LaunchCenter
    Exec '"$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "$INSTDIR\app\LunarOS-Center.ps1"'
FunctionEnd

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "..\LICENSE"
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "English"

Section "LunarOS Core (Smooth + Command Center)" SecCore
    SectionIn RO
    SetOutPath "$INSTDIR"
    File "..\installer\assets\smooth.exe"
    File "..\Install-LunarOS.ps1"
    File "..\Uninstall-LunarOS.ps1"
    File "..\Optimize-Windows-Admin.ps1"
    File "..\Revert-Windows-Extreme.ps1"

    SetOutPath "$INSTDIR\configs"
    File "..\configs\*.toml"
    File "..\configs\*.yaml"
    File "..\configs\*.json"

    SetOutPath "$INSTDIR\tools"
    File "..\tools\os-ctl.ps1"

    SetOutPath "$INSTDIR\app"
    File "..\app\LunarOS-Center.ps1"

    WriteUninstaller "$INSTDIR\Uninstall.exe"

    ; Shortcuts
    CreateDirectory "$SMPROGRAMS\LunarOS"
    CreateShortcut "$SMPROGRAMS\LunarOS\LunarOS Command Center.lnk" "$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" '-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "$INSTDIR\app\LunarOS-Center.ps1"'
    CreateShortcut "$DESKTOP\LunarOS.lnk" "$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" '-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "$INSTDIR\app\LunarOS-Center.ps1"'

    ; Add/Remove Programs entry
    WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\LunarOS" "DisplayName" "LunarOS v1.2.0"
    WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\LunarOS" "DisplayVersion" "1.2.0"
    WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\LunarOS" "Publisher" "Its-Lunar"
    WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\LunarOS" "UninstallString" '"$INSTDIR\Uninstall.exe"'
    WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "Smooth" '"$INSTDIR\smooth.exe"'
SectionEnd

Section "Liquid Glass Config (Full/Balanced)" SecLiquid
    SetOutPath "$LOCALAPPDATA\Smooth"
    File /oname=config.toml "..\configs\smooth-full.toml"
SectionEnd

Section /o "Lite Config (Low-End PC)" SecLite
    SetOutPath "$LOCALAPPDATA\Smooth"
    File /oname=config.toml "..\configs\smooth-lite.toml"
SectionEnd

Section /o "Gamer Config (Smart-Hide in Games)" SecGamer
    SetOutPath "$LOCALAPPDATA\Smooth"
    File /oname=config.toml "..\configs\smooth-gamer.toml"
SectionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
    !insertmacro MUI_DESCRIPTION_TEXT ${SecCore} "Installs Smooth, LunarOS Command Center, scripts, and shortcuts."
    !insertmacro MUI_DESCRIPTION_TEXT ${SecLiquid} "Crystal-clear Liquid Glass preset for desktops and daily drivers."
    !insertmacro MUI_DESCRIPTION_TEXT ${SecLite} "Lightweight wallpaper glass preset (~20-25 MB RAM) for low-end PCs."
    !insertmacro MUI_DESCRIPTION_TEXT ${SecGamer} "Liquid Glass on desktop with smart-hide when playing fullscreen games."
!insertmacro MUI_FUNCTION_DESCRIPTION_END

Section "Uninstall"
    ExecWait 'taskkill /F /IM smooth.exe'
    DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "Smooth"
    DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\LunarOS"
    Delete "$DESKTOP\LunarOS.lnk"
    RMDir /r "$SMPROGRAMS\LunarOS"
    RMDir /r "$INSTDIR"
SectionEnd
