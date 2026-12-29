# LunarOS

A lightweight desktop setup and tuning pack for Windows 10 and 11. Built so you can get a clean, fast, glass-styled desktop without downloading sketchy custom ISOs or breaking your games.

Everything ships with the native **LunarOS Command Center** (`LunarOS_2.0.0_x64-setup.exe`). Defender, TPM, Secure Boot, UAC, and Windows Update stay on, so Vanguard, EAC, BattlEye, Ricochet, and VAC keep working.

## Pick a profile

Run `LunarOS_2.0.0_x64-setup.exe` from [Releases](https://github.com/Its-Lunar/LunarOS/releases/latest) and verify it against `SHA256SUMS.txt`. Then pick what fits your PC:

| Profile | Who it's for | What you get |
| --- | --- | --- |
| **Lite** | Old laptops, 4 to 8 GB RAM, integrated graphics | Smooth with wallpaper glass (no shadows, calm motion, ~20-25 MB RAM), Everything, basic HKCU tweaks |
| **Balanced** | Daily drivers | Liquid Glass Smooth, Everything, Lunar Glass Terminal theme |
| **Full** | Desktops / power users | Everything above plus GlazeWM and Windhawk |
| **Gamer** | Playing games | Liquid Glass on desktop, smart-hide bar when something goes fullscreen, zero capture bloat |

Changed your mind? Run `LunarOS-Setup.exe` and pick **Uninstall** (or run `Uninstall-LunarOS.ps1`). Existing configs are backed up before anything is touched.

## Extra scripts

- **`tools/os-ctl.ps1`** - small helper for everyday stuff:
  - `-Action status` - CPU, RAM, GPU, free space, running tools
  - `-Action clean` - clears `%TEMP%` and stale logs
  - `-Action sync-color` - pulls the accent color from Wallpaper Engine and applies it to Windows DWM, GlazeWM, and Terminal
  - `-Action game-on` / `game-off` - pauses or resumes Wallpaper Engine and flips High Performance / Balanced power plans
  - `-Action startup-audit` - lists autostart apps sorted by RAM
  - `-Action benchmark` - saves a quick RAM/process/disk snapshot to `benchmark.json`
  - `-Action update` - checks GitHub Releases for a newer `LunarOS-Setup.exe`
  - `-Action find -Query "name"` - opens Everything with your search
- **`Optimize-Windows-Extreme.ps1`** (run as Admin) - disables `WSearch` double-indexing, `SysMain`, `DiagTrack`, Game DVR, Delivery Optimization P2P, mouse acceleration, and NTFS `LastAccess`; enables HAGS, Ultimate Performance, and MMCSS priority. Creates a restore point first.
- **`Revert-Windows-Extreme.ps1`** (run as Admin) - puts those back to stock Windows defaults.

## Anti-cheat check

No kernel drivers, no DLL injection, no patched system DLLs.

- Riot Vanguard (Valorant) - works
- Easy Anti-Cheat (Fortnite, Apex) - works
- BattlEye (GTA Online, Siege, PUBG) - works
- Ricochet (Warzone) - works
- VAC (CS2, Dota 2) - works

## Bugs & ideas

Open an issue if something breaks or feels weird. For security issues, check [SECURITY.md](SECURITY.md) instead of posting publicly.

## License

LunarOS itself (the installer, presets, docs, and scripts) is proprietary and not open source. See [LICENSE](LICENSE).

Third-party tools it bundles or installs keep their own licenses. The source code for the customized Smooth binary (GPL-3.0) is over at [Its-Lunar/smooth](https://github.com/Its-Lunar/smooth). Full list in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
