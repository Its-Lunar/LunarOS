<div align="center">

# LunarOS

**Turn any Windows 10/11 PC into a sleek, crystal-clear, ultra-fast desktop.**

[![Release](https://img.shields.io/badge/release-v1.1.0-6094f1?style=flat-square)](https://github.com/Its-Lunar/LunarOS/releases/latest)
[![Platform](https://img.shields.io/badge/platform-Windows%2010%20%2F%2011-0078D4?style=flat-square)]()
[![License](https://img.shields.io/badge/license-Proprietary-red?style=flat-square)](LICENSE)
[![Issues](https://img.shields.io/github/issues/Its-Lunar/LunarOS?style=flat-square&color=6094f1)](https://github.com/Its-Lunar/LunarOS/issues)

*One executable. Three tuned profiles. Zero bloated ISOs. 100% reversible.*

</div>

---

## Why LunarOS?

Stock Windows 11 feels heavy, visually inconsistent, and full of background noise. **Custom ISOs** break updates, security, and anti-cheat.

**LunarOS** gives you the **Custom OS feel and speed** safely:
- **Apple-inspired Liquid Glass** — Schlick-Fresnel crown-glass optics, cursor-reactive Blinn-Phong glint, and zero muddy fog.
- **Runs even on low-end PCs** — **Lite** mode drops Smooth down to **~20–25 MB RAM and ~0% idle CPU/GPU**.
- **Wallpaper Engine reactive theming** — automatically extracts and matches your live wallpaper accent across Windows DWM, Smooth, GlazeWM, and Windows Terminal.
- **Modern tool suite** — native Rust Task Manager (**Argus**), instant NTFS search (**Everything**), tiling WM (**GlazeWM**), OS-wide styling (**Windhawk**), and **Lunar Glass** Windows Terminal.
- **100% safe & reversible** — Windows Defender, SmartScreen, UAC, and Windows Update stay **enabled**. Automatic backups before every change.

---

## Profiles

Choose your profile right inside **`LunarOS-Setup.exe`**:

| Profile | Best For | Glass & Motion | Included Stack |
|---|---|---|---|
| **Lite** | Low-end PCs, 4–8 GB RAM, integrated GPUs | Wallpaper glass, zero shadows, calm motion (~20–25 MB RAM) | Smooth (Lite) + Everything + safe HKCU tweaks |
| **Balanced** | Daily laptops & mid-range PCs | Liquid Glass, snappy springs, volume `%`, spinning vinyl | Smooth (Full) + Everything + Argus + Terminal theme |
| **Full** | Desktop & power users (16+ GB RAM) | Full Schlick-Fresnel Liquid Glass + reactive accent sync | Smooth + Everything + Argus + GlazeWM + Windhawk + Terminal |
| **Gamer** | Gamers (100% anti-cheat safe) | Liquid Glass on desktop, smart-hide + zero overhead in games | Smooth (Gamer) + Everything + Argus + GlazeWM + Windhawk + Terminal |
| **Uninstall / Revert** | Clean rollback | Restores backed-up configs & Windows defaults | Removes autostart & reverts HKCU tweaks |

---

## Anti-Cheat Compatibility

Because **LunarOS** uses **zero kernel drivers, zero DLL injection into games, zero modified Windows files, and keeps Defender / TPM / Secure Boot enabled**, every major anti-cheat works out of the box:

| Anti-Cheat | Examples | Status |
|---|---|---|
| **Riot Vanguard** | Valorant, League of Legends | Supported |
| **Easy Anti-Cheat (EAC)** | Fortnite, Apex Legends, Elden Ring | Supported |
| **BattlEye** | GTA V Online, Rainbow Six Siege, PUBG | Supported |
| **Ricochet** | Call of Duty / Warzone | Supported |
| **Valve Anti-Cheat (VAC)** | CS2, Dota 2, TF2 | Supported |

---

## Quick Start

1. Download **`LunarOS-Setup.exe`** from the [Latest Release](https://github.com/Its-Lunar/LunarOS/releases/latest).
2. Double-click **`LunarOS-Setup.exe`**.
3. Pick **Lite**, **Balanced**, or **Full** (or **Uninstall / Revert**).
4. Optional: for extra SSD/gaming gains, run **`Optimize-Windows-Admin.ps1`** in **PowerShell (As Administrator)** and reboot once.

### Everyday Control (`os-ctl.ps1`)
| Command | Action |
|---|---|
| `os-ctl.ps1 -Action status` | Live CPU, RAM, GPU, `C:\` free space & stack footprint |
| `os-ctl.ps1 -Action clean` | Safe temp & log cleanup with before/after numbers |
| `os-ctl.ps1 -Action sync-color` | Sync Windows DWM, GlazeWM & Terminal to Wallpaper Engine |
| `os-ctl.ps1 -Action anim-fast` | Crisp Windows UI & menu animations (`MenuShowDelay = 0`) |
| `os-ctl.ps1 -Action game-on` / `game-off` | Pause Wallpaper Engine + switch power plan for gaming, restore after |
| `os-ctl.ps1 -Action benchmark` | Save live RAM, process count, disk & stack snapshot to `benchmark.json` |
| `os-ctl.ps1 -Action startup-audit` | List HKCU autostart apps sorted by RAM usage |
| `os-ctl.ps1 -Action update` | Check GitHub Releases & download the latest `LunarOS-Setup.exe` |
| `os-ctl.ps1 -Action restart-smooth` | Clean detached restart of Smooth |
| `os-ctl.ps1 -Action find -Query "<name>"` | Instant NTFS search via Everything |

---

## Roadmap
- [x] `LunarOS-Setup.exe` single-file interactive installer (`v1.1.0`)
- [x] Lite / Balanced / Full / Gamer / Uninstall profiles
- [x] Built-in auto-updater (`--update` / `os-ctl.ps1 -Action update`)
- [x] Game Mode (`game-on` / `game-off`), benchmark snapshot & startup audit
- [x] Schlick-Fresnel Liquid Glass + Blinn-Phong cursor glint
- [x] Wallpaper Engine live accent sync
- [x] Argus Task Manager + Everything + GlazeWM + Windhawk + Lunar Glass Terminal
- [ ] Native Win32 dark-glass GUI wizard for `LunarOS-Setup.exe` (`v2.0.0`)
- [ ] Smooth UI sliders for Glass Clarity, Rim Brightness & Reactive Glint (`v2.0.0`)
- [ ] Improved missing app logo fallbacks in Smooth (`v2.0.0`)

---

## Issues & Feedback
Found a bug or have an idea? Open an issue using the templates in [**Issues**](https://github.com/Its-Lunar/LunarOS/issues). Security vulnerabilities should follow [SECURITY.md](SECURITY.md).

## License & Legal
- **LunarOS** (installer, branding, documentation, presets, and automation scripts): **Proprietary — All Rights Reserved.** Publicly viewable for issue tracking, downloads, and feedback. See [LICENSE](LICENSE).
- **Third-party open-source components** (including GPL-3.0 `smooth` source at [`Its-Lunar/smooth`](https://github.com/Its-Lunar/smooth), `Argus`, `GlazeWM`, `Windhawk`, `Everything`, `Files`) remain licensed under their respective original licenses. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
