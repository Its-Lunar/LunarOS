// Single-file installer for LunarOS. Embeds Smooth, configs, and scripts.
use std::fs;
use std::io::{self, Write};
use std::path::{Path, PathBuf};
use std::process::Command;

const SMOOTH_EXE: &[u8] = include_bytes!("../assets/smooth.exe");
const SMOOTH_LITE: &str = include_str!("../../configs/smooth-lite.toml");
const SMOOTH_FULL: &str = include_str!("../../configs/smooth-full.toml");
const SMOOTH_GAMER: &str = include_str!("../../configs/smooth-gamer.toml");
const GLAZEWM_YAML: &str = include_str!("../../configs/glazewm.yaml");
const WT_SCHEME: &str = include_str!("../../configs/terminal-lunar-glass.json");
const INSTALL_PS1: &str = include_str!("../../Install-LunarOS.ps1");
const UNINSTALL_PS1: &str = include_str!("../../Uninstall-LunarOS.ps1");
const OPTIMIZE_ADMIN_PS1: &str = include_str!("../../Optimize-Windows-Admin.ps1");
const OS_CTL_PS1: &str = include_str!("../../tools/os-ctl.ps1");

fn banner() {
    println!();
    println!("  LunarOS Setup v1.1.0");
    println!("  (c) 2026 Its-Lunar. Smooth is GPL-3.0: github.com/Its-Lunar/smooth");
    println!();
}

fn write_text(path: &Path, text: &str) -> io::Result<()> {
    if let Some(parent) = path.parent() {
        fs::create_dir_all(parent)?;
    }
    fs::write(path, text)
}

fn stage_payload(dir: &Path) -> io::Result<()> {
    let _ = fs::remove_dir_all(dir);
    fs::create_dir_all(dir.join("bin"))?;
    fs::create_dir_all(dir.join("configs"))?;
    fs::create_dir_all(dir.join("tools"))?;
    fs::write(dir.join("bin").join("smooth.exe"), SMOOTH_EXE)?;
    write_text(&dir.join("configs").join("smooth-lite.toml"), SMOOTH_LITE)?;
    write_text(&dir.join("configs").join("smooth-full.toml"), SMOOTH_FULL)?;
    write_text(&dir.join("configs").join("smooth-gamer.toml"), SMOOTH_GAMER)?;
    write_text(&dir.join("configs").join("glazewm.yaml"), GLAZEWM_YAML)?;
    write_text(&dir.join("configs").join("terminal-lunar-glass.json"), WT_SCHEME)?;
    write_text(&dir.join("Install-LunarOS.ps1"), INSTALL_PS1)?;
    write_text(&dir.join("Uninstall-LunarOS.ps1"), UNINSTALL_PS1)?;
    write_text(&dir.join("Optimize-Windows-Admin.ps1"), OPTIMIZE_ADMIN_PS1)?;
    write_text(&dir.join("tools").join("os-ctl.ps1"), OS_CTL_PS1)?;
    Ok(())
}

fn run_ps(script: &Path, extra_args: &[&str]) -> i32 {
    let status = Command::new("powershell")
        .arg("-NoProfile")
        .arg("-ExecutionPolicy")
        .arg("Bypass")
        .arg("-File")
        .arg(script)
        .args(extra_args)
        .status();
    match status {
        Ok(s) => s.code().unwrap_or(1),
        Err(e) => {
            eprintln!("could not start powershell: {e}");
            1
        }
    }
}

fn pause() {
    print!("\n  press enter to close...");
    let _ = io::stdout().flush();
    let mut s = String::new();
    let _ = io::stdin().read_line(&mut s);
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let dry_run = args.iter().any(|a| a.eq_ignore_ascii_case("--dry-run"));
    let stage: PathBuf = std::env::temp_dir().join("LunarOS-Setup-v1");

    let choice = if args.iter().any(|a| a.eq_ignore_ascii_case("--lite")) {
        Some("1")
    } else if args.iter().any(|a| a.eq_ignore_ascii_case("--balanced")) {
        Some("2")
    } else if args.iter().any(|a| a.eq_ignore_ascii_case("--full")) {
        Some("3")
    } else if args.iter().any(|a| a.eq_ignore_ascii_case("--gamer")) {
        Some("4")
    } else if args.iter().any(|a| a.eq_ignore_ascii_case("--uninstall")) {
        Some("5")
    } else if args.iter().any(|a| a.eq_ignore_ascii_case("--status")) {
        Some("6")
    } else if args.iter().any(|a| a.eq_ignore_ascii_case("--update")) {
        Some("7")
    } else if args.iter().any(|a| a.eq_ignore_ascii_case("--benchmark")) {
        Some("8")
    } else {
        None
    };

    banner();
    let picked = match choice {
        Some(c) => c.to_string(),
        None => {
            println!("  1) Lite       - low-end PCs, wallpaper glass, ~20-25 MB RAM");
            println!("  2) Balanced   - daily driver, liquid glass + Everything + Terminal");
            println!("  3) Full       - everything above + GlazeWM + Windhawk");
            println!("  4) Gamer      - liquid glass, smart-hide bar in fullscreen games");
            println!("  5) Uninstall  - restore backups and undo changes");
            println!("  6) Status     - check CPU, RAM, GPU, disk");
            println!("  7) Update     - check GitHub for a newer build");
            println!("  8) Benchmark  - save a RAM/process snapshot");
            println!("  9) Exit\n");
            print!("  > ");
            let _ = io::stdout().flush();
            let mut input = String::new();
            let _ = io::stdin().read_line(&mut input);
            input.trim().to_string()
        }
    };

    if picked == "9" || picked.is_empty() {
        return;
    }

    if let Err(e) = stage_payload(&stage) {
        eprintln!("failed to unpack files: {e}");
        if choice.is_none() {
            pause();
        }
        std::process::exit(1);
    }

    let code = match picked.as_str() {
        "1" | "2" | "3" | "4" => {
            let profile = match picked.as_str() {
                "1" => "Lite",
                "2" => "Balanced",
                "3" => "Full",
                _ => "Gamer",
            };
            let mut a = vec!["-Profile", profile];
            if dry_run {
                a.push("-DryRun");
            }
            run_ps(&stage.join("Install-LunarOS.ps1"), &a)
        }
        "5" => run_ps(&stage.join("Uninstall-LunarOS.ps1"), &[]),
        "6" => run_ps(&stage.join("tools").join("os-ctl.ps1"), &["-Action", "status"]),
        "7" => run_ps(&stage.join("tools").join("os-ctl.ps1"), &["-Action", "update"]),
        "8" => run_ps(&stage.join("tools").join("os-ctl.ps1"), &["-Action", "benchmark"]),
        _ => {
            println!("invalid choice: {picked}");
            1
        }
    };

    // Keep the admin script around after install; clean up for one-shot commands.
    if matches!(picked.as_str(), "5" | "6" | "7" | "8") {
        let _ = fs::remove_dir_all(&stage);
    } else if !dry_run {
        println!("\n  optional admin tweaks (run powershell as admin):");
        println!("  powershell -ExecutionPolicy Bypass -File \"{}\"", stage.join("Optimize-Windows-Admin.ps1").display());
    }

    if choice.is_none() {
        pause();
    }
    std::process::exit(code);
}
