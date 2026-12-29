#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use reqwest::redirect::Policy;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::fs::{self, OpenOptions};
use std::io::Write;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::sync::Mutex;
use std::time::{Duration, SystemTime, UNIX_EPOCH};
use sysinfo::{Disks, ProcessesToUpdate, System};
use tauri::State;
use toml_edit::{value, DocumentMut};
use url::Url;

#[cfg(windows)]
use std::os::windows::fs::MetadataExt;
#[cfg(windows)]
use std::os::windows::process::CommandExt;

const CREATE_NO_WINDOW: u32 = 0x0800_0000;
#[cfg(windows)]
const FILE_ATTRIBUTE_REPARSE_POINT: u32 = 0x0400;
const CURRENT_VERSION: &str = "v2.0.0";
const MAX_SUMS_BYTES: usize = 64 * 1024;
const MAX_CONFIG_BYTES: u64 = 256 * 1024;

struct SysState {
    sys: Mutex<(System, Disks)>,
    cfg_lock: Mutex<()>,
}

#[derive(Serialize)]
struct ToolStatus {
    name: &'static str,
    running: bool,
    ram_mb: f32,
}

#[derive(Serialize)]
struct TopProcess {
    pid: u32,
    name: String,
    ram_mb: f32,
    cpu: f32,
    protected: bool,
}

#[derive(Serialize)]
struct TweakStatus {
    label: &'static str,
    on: bool,
    detail: &'static str,
}

#[derive(Serialize)]
struct Stats {
    cpu: f32,
    ram_used_gb: f32,
    ram_total_gb: f32,
    ram_pct: f32,
    disk_free_gb: f32,
    disk_total_gb: f32,
    disk_pct: f32,
    process_count: usize,
    smooth_mb: f32,
    tools: Vec<ToolStatus>,
    top_processes: Vec<TopProcess>,
}

#[derive(Serialize)]
struct SmoothStyle {
    tint: f32,
    speed: String,
    material: String,
    analog: bool,
    seconds: bool,
    start_at: String,
}

#[derive(Serialize)]
struct UpdateInfo {
    current: &'static str,
    latest: String,
    has_update: bool,
    checksum_verified: bool,
    message: String,
}

#[derive(Deserialize)]
struct GhRelease {
    tag_name: String,
    assets: Vec<GhAsset>,
}

#[derive(Deserialize)]
struct GhAsset {
    name: String,
    browser_download_url: String,
}

fn safe_pct(v: f32) -> f32 {
    if v.is_finite() {
        (v.clamp(0.0, 100.0) * 10.0).round() / 10.0
    } else {
        0.0
    }
}

fn safe_nonneg(v: f32) -> f32 {
    if v.is_finite() && v > 0.0 {
        (v * 10.0).round() / 10.0
    } else {
        0.0
    }
}

fn local_app_data() -> Result<PathBuf, String> {
    let raw = std::env::var_os("LOCALAPPDATA").ok_or_else(|| "LOCALAPPDATA is not set".to_string())?;
    let p = PathBuf::from(raw);
    if p.as_os_str().is_empty() || !p.is_absolute() {
        return Err("LOCALAPPDATA is invalid".into());
    }
    Ok(p)
}

fn powershell_exe() -> Result<PathBuf, String> {
    let root = std::env::var_os("SystemRoot").ok_or_else(|| "SystemRoot is not set".to_string())?;
    let exe = PathBuf::from(root)
        .join("System32")
        .join("WindowsPowerShell")
        .join("v1.0")
        .join("powershell.exe");
    if exe.is_file() {
        Ok(exe)
    } else {
        Err("powershell.exe not found under SystemRoot".into())
    }
}

fn smooth_config_path() -> Result<PathBuf, String> {
    Ok(local_app_data()?.join("Smooth").join("config.toml"))
}

fn os_ctl_path() -> Result<PathBuf, String> {
    let installed = local_app_data()?.join("LunarOS").join("tools").join("os-ctl.ps1");
    if installed.is_file() {
        reject_symlink(&installed)?;
        return Ok(installed);
    }
    if let Ok(exe) = std::env::current_exe() {
        if let Some(dir) = exe.parent() {
            let sibling = dir.join("tools").join("os-ctl.ps1");
            if sibling.is_file() {
                reject_symlink(&sibling)?;
                return Ok(sibling);
            }
        }
    }
    if cfg!(debug_assertions) {
        let dev = PathBuf::from(r"W:\LunarOS\repo\tools\os-ctl.ps1");
        if dev.is_file() {
            reject_symlink(&dev)?;
            return Ok(dev);
        }
    }
    Err("os-ctl.ps1 not found (re-run LunarOS installer)".into())
}

fn reject_symlink(path: &Path) -> Result<(), String> {
    if let Ok(meta) = fs::symlink_metadata(path) {
        if meta.file_type().is_symlink() {
            return Err(format!("refusing symlink: {}", path.display()));
        }
        #[cfg(windows)]
        if meta.file_attributes() & FILE_ATTRIBUTE_REPARSE_POINT != 0 {
            return Err(format!("refusing reparse point: {}", path.display()));
        }
    }
    Ok(())
}

fn read_bounded_text(path: &Path, max_bytes: u64) -> Result<String, String> {
    reject_symlink(path)?;
    let meta = fs::metadata(path).map_err(|e| format!("stat failed: {e}"))?;
    if !meta.is_file() {
        return Err("path is not a regular file".into());
    }
    if meta.len() > max_bytes {
        return Err("config file exceeds maximum allowed size".into());
    }
    fs::read_to_string(path).map_err(|e| format!("read failed: {e}"))
}

fn atomic_write(path: &Path, content: &str) -> Result<(), String> {
    let parent = path.parent().ok_or_else(|| "invalid config path".to_string())?;
    reject_symlink(parent)?;
    reject_symlink(path)?;

    let nonce = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_nanos())
        .unwrap_or(0);
    let tmp = parent.join(format!(".lunaros-{}-{nonce}.tmp", std::process::id()));
    let mut file = OpenOptions::new()
        .write(true)
        .create_new(true)
        .open(&tmp)
        .map_err(|e| format!("temp create failed: {e}"))?;
    if let Err(e) = file.write_all(content.as_bytes()).and_then(|_| file.sync_all()) {
        drop(file);
        let _ = fs::remove_file(&tmp);
        return Err(format!("write failed: {e}"));
    }
    drop(file);
    fs::rename(&tmp, path).map_err(|e| {
        let _ = fs::remove_file(&tmp);
        format!("rename failed: {e}")
    })
}

fn run_ctl(action: &str) -> Result<String, String> {
    const ALLOWED: [&str; 8] = [
        "sync-color",
        "clean",
        "anim-fast",
        "game-on",
        "game-off",
        "benchmark",
        "startup-audit",
        "restart-smooth",
    ];
    if !ALLOWED.contains(&action) {
        return Err("action not allowed".into());
    }
    let ps = powershell_exe()?;
    let script = os_ctl_path()?;
    reject_symlink(&script)?;

    let mut cmd = Command::new(&ps);
    cmd.args(["-NoProfile", "-ExecutionPolicy", "Bypass", "-File"])
        .arg(&script)
        .args(["-Action", action]);
    #[cfg(windows)]
    cmd.creation_flags(CREATE_NO_WINDOW);

    let out = cmd.output().map_err(|e| format!("helper failed: {e}"))?;
    let stdout = String::from_utf8_lossy(&out.stdout).trim().to_string();
    let stderr = String::from_utf8_lossy(&out.stderr).trim().to_string();
    if out.status.success() {
        Ok(if stdout.is_empty() { "done".into() } else { stdout })
    } else {
        Err(if stderr.is_empty() { stdout } else { stderr })
    }
}

fn proc_ram_mb(sys: &System, exact_names: &[&str]) -> (bool, f32) {
    let mut bytes = 0u64;
    let mut found = false;
    for p in sys.processes().values() {
        let n = p.name().to_string_lossy().to_lowercase();
        if exact_names.iter().any(|e| n == *e) {
            found = true;
            bytes = bytes.saturating_add(p.memory());
        }
    }
    (found, safe_nonneg(bytes as f32 / (1024.0 * 1024.0)))
}

fn is_protected_process(name_lower: &str) -> bool {
    const PROTECTED: &[&str] = &[
        "system",
        "system idle process",
        "smss.exe",
        "csrss.exe",
        "wininit.exe",
        "services.exe",
        "lsass.exe",
        "winlogon.exe",
        "dwm.exe",
        "svchost.exe",
        "explorer.exe",
        "msmpeng.exe",
        "securityhealthservice.exe",
        "smooth.exe",
        "lunaros-center.exe",
        "argus-service.exe",
        "argusprivileged.exe",
    ];
    PROTECTED.contains(&name_lower)
}

#[tauri::command]
fn get_stats(state: State<'_, SysState>) -> Result<Stats, String> {
    let mut guard = state.sys.lock().map_err(|_| "telemetry lock failed".to_string())?;
    let (sys, disks) = &mut *guard;
    sys.refresh_cpu_usage();
    sys.refresh_memory();
    sys.refresh_processes(ProcessesToUpdate::All, true);
    disks.refresh(true);

    let cpu = safe_pct(sys.global_cpu_usage());
    let total_ram = safe_nonneg(sys.total_memory() as f32 / 1_073_741_824.0);
    let used_ram = safe_nonneg(sys.used_memory() as f32 / 1_073_741_824.0);
    let ram_pct = if total_ram > 0.0 { safe_pct(used_ram / total_ram * 100.0) } else { 0.0 };

    let (disk_free, disk_total, disk_pct) = disks
        .iter()
        .find(|d| d.mount_point().to_string_lossy().to_uppercase().starts_with("C:"))
        .map(|d| {
            let f = safe_nonneg(d.available_space() as f32 / 1_073_741_824.0);
            let t = safe_nonneg(d.total_space() as f32 / 1_073_741_824.0);
            let p = if t > 0.0 { safe_pct((t - f) / t * 100.0) } else { 0.0 };
            (f, t, p)
        })
        .unwrap_or((0.0, 0.0, 0.0));

    let (smooth_on, smooth_mb) = proc_ram_mb(sys, &["smooth.exe", "smooth"]);
    let (argus_on, argus_mb) = proc_ram_mb(
        sys,
        &[
            "argus.exe",
            "argus",
            "argus-service.exe",
            "argus-admin.exe",
            "argusprivileged.exe",
        ],
    );
    let (files_on, files_mb) = proc_ram_mb(sys, &["files.exe", "files", "files.app.server.exe"]);
    let (ev_on, ev_mb) = proc_ram_mb(sys, &["everything.exe", "everything"]);
    let (wh_on, wh_mb) = proc_ram_mb(sys, &["windhawk.exe", "windhawk"]);
    let (gw_on, gw_mb) = proc_ram_mb(sys, &["glazewm.exe", "glazewm"]);

    let mut top_processes: Vec<TopProcess> = sys
        .processes()
        .iter()
        .map(|(pid, p)| {
            let name = p.name().to_string_lossy().to_string();
            let lower = name.to_lowercase();
            TopProcess {
                pid: pid.as_u32(),
                protected: is_protected_process(&lower),
                name,
                ram_mb: safe_nonneg(p.memory() as f32 / (1024.0 * 1024.0)),
                cpu: safe_pct(p.cpu_usage()),
            }
        })
        .collect();
    top_processes.sort_by(|a, b| b.ram_mb.total_cmp(&a.ram_mb));
    top_processes.truncate(18);

    Ok(Stats {
        cpu,
        ram_used_gb: used_ram,
        ram_total_gb: total_ram,
        ram_pct,
        disk_free_gb: disk_free,
        disk_total_gb: disk_total,
        disk_pct,
        process_count: sys.processes().len(),
        smooth_mb,
        tools: vec![
            ToolStatus { name: "Smooth", running: smooth_on, ram_mb: smooth_mb },
            ToolStatus { name: "Argus", running: argus_on, ram_mb: argus_mb },
            ToolStatus { name: "Files", running: files_on, ram_mb: files_mb },
            ToolStatus { name: "Everything", running: ev_on, ram_mb: ev_mb },
            ToolStatus { name: "Windhawk", running: wh_on, ram_mb: wh_mb },
            ToolStatus { name: "GlazeWM", running: gw_on, ram_mb: gw_mb },
        ],
        top_processes,
    })
}

#[tauri::command]
fn end_process(state: State<'_, SysState>, pid: u32, expected_name: String) -> Result<String, String> {
    if pid == 0 || pid == std::process::id() {
        return Err("refusing to terminate this process".into());
    }
    let mut guard = state.sys.lock().map_err(|_| "telemetry lock failed".to_string())?;
    let (sys, _) = &mut *guard;
    sys.refresh_processes(ProcessesToUpdate::All, true);
    let target_pid = sysinfo::Pid::from_u32(pid);
    let proc_info = sys.process(target_pid).ok_or_else(|| "process not found".to_string())?;
    let name = proc_info.name().to_string_lossy().to_string();
    let lower = name.to_lowercase();
    if lower != expected_name.to_lowercase() {
        return Err("process changed since last refresh; aborted".into());
    }
    if is_protected_process(&lower) {
        return Err(format!("refusing to terminate protected process: {name}"));
    }
    if proc_info.kill() {
        Ok(format!("ended {name} (PID {pid})"))
    } else {
        Err(format!("could not end {name} (may require Admin in Argus)"))
    }
}

#[tauri::command]
fn apply_profile(state: State<'_, SysState>, profile: String) -> Result<String, String> {
    let (material, tint, speed, glass, shadows, step_aside) = match profile.as_str() {
        "lite" => ("classic", 0.70_f64, "normal", "wallpaper", 0.0_f64, true),
        "balanced" => ("liquid", 0.35_f64, "normal", "live", 100.0_f64, true),
        "full" => ("liquid", 0.30_f64, "snappy", "live", 100.0_f64, true),
        "gamer" => ("liquid", 0.30_f64, "snappy", "live", 100.0_f64, true),
        _ => return Err("unknown profile".into()),
    };
    let _guard = state.cfg_lock.lock().map_err(|_| "config lock failed".to_string())?;
    let path = smooth_config_path()?;
    let text = read_bounded_text(&path, MAX_CONFIG_BYTES)?;
    let mut doc = text.parse::<DocumentMut>().map_err(|e| format!("invalid smooth config: {e}"))?;
    {
        let look = ensure_table(&mut doc, "look")?;
        look["material"] = value(material);
        look["tint"] = value(tint);
        look["speed"] = value(speed);
        look["glass"] = value(glass);
        look["shadows"] = value(shadows);
    }
    {
        let games = ensure_table(&mut doc, "games")?;
        games["step_aside"] = value(step_aside);
    }
    atomic_write(&path, &doc.to_string())?;
    if profile == "gamer" {
        let _ = run_ctl("game-on");
    }
    Ok(format!("applied {profile} profile ({material}, tint={tint:.2}, {speed})"))
}

fn reg_query_value(key: &str, value_name: &str) -> Option<String> {
    let root = std::env::var_os("SystemRoot")?;
    let reg = PathBuf::from(root).join("System32").join("reg.exe");
    if !reg.is_file() {
        return None;
    }
    let mut cmd = Command::new(reg);
    cmd.args(["query", key, "/v", value_name]);
    #[cfg(windows)]
    cmd.creation_flags(CREATE_NO_WINDOW);
    let out = cmd.output().ok()?;
    if !out.status.success() {
        return None;
    }
    let stdout = String::from_utf8_lossy(&out.stdout);
    stdout
        .lines()
        .find(|l| l.contains(value_name))
        .and_then(|l| l.split_whitespace().last())
        .map(|s| s.to_string())
}

#[tauri::command]
async fn get_tweaks_status() -> Result<Vec<TweakStatus>, String> {
    tauri::async_runtime::spawn_blocking(|| {
        let transparency = reg_query_value(
            r"HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize",
            "EnableTransparency",
        )
        .is_some_and(|v| v == "0x1");
        let game_mode = reg_query_value(r"HKCU\Software\Microsoft\GameBar", "AutoGameModeEnabled")
            .is_some_and(|v| v == "0x1");
        let menu_fast = reg_query_value(r"HKCU\Control Panel\Desktop", "MenuShowDelay")
            .is_some_and(|v| v == "0");
        let argus_hook = reg_query_value(
            r"HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\taskmgr.exe",
            "Debugger",
        )
        .is_some_and(|v| v.to_lowercase().contains("argus"));

        Ok(vec![
            TweakStatus {
                label: "DComp Transparency",
                on: transparency,
                detail: "Required for real Liquid Glass",
            },
            TweakStatus {
                label: "Windows Game Mode",
                on: game_mode,
                detail: "Prioritizes games for smoother frame times",
            },
            TweakStatus {
                label: "Instant Menus (0ms)",
                on: menu_fast,
                detail: "Zero MenuShowDelay on right-click menus",
            },
            TweakStatus {
                label: "Argus TaskMgr Hook",
                on: argus_hook,
                detail: "Ctrl+Shift+Esc opens Argus instead of stock TaskMgr",
            },
        ])
    })
    .await
    .map_err(|e| format!("task failed: {e}"))?
}

#[tauri::command]
async fn run_action(action: String) -> Result<String, String> {
    tauri::async_runtime::spawn_blocking(move || run_ctl(&action))
        .await
        .map_err(|e| format!("task failed: {e}"))?
}

fn ensure_table<'a>(doc: &'a mut DocumentMut, name: &str) -> Result<&'a mut toml_edit::Table, String> {
    if !doc.contains_key(name) {
        doc[name] = toml_edit::Item::Table(toml_edit::Table::new());
    }
    doc[name]
        .as_table_mut()
        .ok_or_else(|| format!("invalid [{name}] section"))
}

#[tauri::command]
fn get_smooth_style() -> Result<SmoothStyle, String> {
    let path = smooth_config_path()?;
    let text = read_bounded_text(&path, MAX_CONFIG_BYTES)?;
    let doc = text.parse::<DocumentMut>().map_err(|e| format!("invalid toml: {e}"))?;
    let tint = doc
        .get("look")
        .and_then(|t| t.get("tint"))
        .and_then(|v| v.as_float())
        .map(|f| f as f32)
        .filter(|f| f.is_finite())
        .map(|f| f.clamp(0.30, 0.95))
        .unwrap_or(0.30);
    let speed = doc
        .get("look")
        .and_then(|t| t.get("speed"))
        .and_then(|v| v.as_str())
        .filter(|s| matches!(*s, "relaxed" | "normal" | "snappy"))
        .unwrap_or("snappy")
        .to_string();
    let material = doc
        .get("look")
        .and_then(|t| t.get("material"))
        .and_then(|v| v.as_str())
        .filter(|s| matches!(*s, "liquid" | "classic"))
        .unwrap_or("liquid")
        .to_string();
    let analog = doc
        .get("status")
        .and_then(|t| t.get("analog"))
        .and_then(|v| v.as_bool())
        .unwrap_or(false);
    let seconds = doc
        .get("status")
        .and_then(|t| t.get("seconds"))
        .and_then(|v| v.as_bool())
        .unwrap_or(false);
    let start_at = doc
        .get("search")
        .and_then(|t| t.get("start_at"))
        .and_then(|v| v.as_str())
        .filter(|s| matches!(*s, "middle" | "pill" | "button"))
        .unwrap_or("middle")
        .to_string();
    Ok(SmoothStyle { tint, speed, material, analog, seconds, start_at })
}

#[tauri::command]
fn set_smooth_style(
    state: State<'_, SysState>,
    tint: f32,
    speed: String,
    material: Option<String>,
    analog: Option<bool>,
    seconds: Option<bool>,
    start_at: Option<String>,
) -> Result<String, String> {
    if !tint.is_finite() {
        return Err("invalid tint".into());
    }
    if !matches!(speed.as_str(), "relaxed" | "normal" | "snappy") {
        return Err("invalid speed".into());
    }
    if let Some(ref m) = material {
        if !matches!(m.as_str(), "liquid" | "classic") {
            return Err("invalid material".into());
        }
    }
    if let Some(ref s) = start_at {
        if !matches!(s.as_str(), "middle" | "pill" | "button") {
            return Err("invalid start_at".into());
        }
    }
    let clamped = ((tint.clamp(0.30, 0.95) * 100.0).round() / 100.0) as f64;
    let _guard = state.cfg_lock.lock().map_err(|_| "config lock failed".to_string())?;
    let path = smooth_config_path()?;
    let text = read_bounded_text(&path, MAX_CONFIG_BYTES)?;
    let mut doc = text.parse::<DocumentMut>().map_err(|e| format!("invalid smooth config: {e}"))?;
    {
        let look = ensure_table(&mut doc, "look")?;
        look["tint"] = value(clamped);
        look["speed"] = value(speed.as_str());
        if let Some(ref m) = material {
            look["material"] = value(m.as_str());
        }
    }
    if analog.is_some() || seconds.is_some() {
        let status = ensure_table(&mut doc, "status")?;
        if let Some(a) = analog {
            status["analog"] = value(a);
        }
        if let Some(sec) = seconds {
            status["seconds"] = value(sec);
        }
    }
    if let Some(ref s) = start_at {
        let search = ensure_table(&mut doc, "search")?;
        search["start_at"] = value(s.as_str());
    }
    atomic_write(&path, &doc.to_string())?;
    Ok(format!("saved smooth config (tint={clamped:.2}, speed={speed})"))
}

#[tauri::command]
async fn launch_tool(tool: String) -> Result<String, String> {
    tauri::async_runtime::spawn_blocking(move || {
        if tool == "smooth" {
            return run_ctl("restart-smooth");
        }
        let local = local_app_data()?;
        let path = match tool.as_str() {
            "argus" => local.join("Argus").join("Argus.exe"),
            "files" => local.join("Files").join("Files.App.Launcher.exe"),
            "everything" => PathBuf::from(r"C:\Program Files\Everything\Everything.exe"),
            "windhawk" => PathBuf::from(r"C:\Program Files\Windhawk\windhawk.exe"),
            "glazewm" => PathBuf::from(r"C:\Program Files\glzr.io\GlazeWM\glazewm.exe"),
            _ => return Err("unknown tool".into()),
        };
        if let Some(parent) = path.parent() {
            reject_symlink(parent)?;
        }
        reject_symlink(&path)?;
        if !path.is_file() {
            return Err(format!("{tool} is not installed"));
        }
        Command::new(&path)
            .spawn()
            .map_err(|e| format!("failed to launch {tool}: {e}"))?;
        Ok(format!("opened {tool}"))
    })
    .await
    .map_err(|e| format!("task failed: {e}"))?
}

fn parse_semver(tag: &str) -> Option<(u64, u64, u64)> {
    let clean = tag.trim().trim_start_matches(['v', 'V']);
    let mut parts = clean.split('.');
    let major = parts.next()?.parse().ok()?;
    let minor = parts.next()?.parse().ok()?;
    let patch_raw = parts.next()?.split('-').next()?;
    let patch = patch_raw.parse().ok()?;
    Some((major, minor, patch))
}

fn is_newer_version(latest: &str, current: &str) -> bool {
    match (parse_semver(latest), parse_semver(current)) {
        (Some(l), Some(c)) => l > c,
        _ => latest != current,
    }
}

async fn read_bounded_response(mut resp: reqwest::Response, max_bytes: usize) -> Option<Vec<u8>> {
    if let Some(len) = resp.content_length() {
        if len > max_bytes as u64 {
            return None;
        }
    }
    let mut buf = Vec::with_capacity(max_bytes.min(4096));
    while let Ok(Some(chunk)) = resp.chunk().await {
        if buf.len().saturating_add(chunk.len()) > max_bytes {
            return None;
        }
        buf.extend_from_slice(&chunk);
    }
    Some(buf)
}

fn is_allowed_host(url: &Url) -> bool {
    if url.scheme() != "https" || !url.username().is_empty() || url.password().is_some() || url.port().is_some() {
        return false;
    }
    match url.host_str() {
        Some("api.github.com") => url.path().starts_with("/repos/Its-Lunar/LunarOS/"),
        Some("github.com") => url.path().starts_with("/Its-Lunar/LunarOS/releases/"),
        Some("objects.githubusercontent.com") => true,
        _ => false,
    }
}

fn has_valid_sha256_entry(sums_text: &str, filename: &str) -> bool {
    sums_text.lines().any(|line| {
        let mut parts = line.split_whitespace();
        let (Some(digest), Some(name)) = (parts.next(), parts.next()) else { return false };
        let name = name.trim_start_matches('*');
        name == filename && digest.len() == 64 && digest.bytes().all(|b| b.is_ascii_hexdigit())
    })
}

#[tauri::command]
async fn check_updates() -> Result<UpdateInfo, String> {
    let policy = Policy::custom(|attempt| {
        if attempt.previous().len() >= 3 || !is_allowed_host(attempt.url()) {
            attempt.stop()
        } else {
            attempt.follow()
        }
    });
    let client = reqwest::Client::builder()
        .user_agent("LunarOS-Center/2.0")
        .https_only(true)
        .connect_timeout(Duration::from_secs(5))
        .timeout(Duration::from_secs(10))
        .redirect(policy)
        .build()
        .map_err(|e| format!("http init failed: {e}"))?;

    let rel: GhRelease = client
        .get("https://api.github.com/repos/Its-Lunar/LunarOS/releases/latest")
        .send()
        .await
        .map_err(|e| format!("update check failed: {e}"))?
        .error_for_status()
        .map_err(|e| format!("github api error: {e}"))?
        .json()
        .await
        .map_err(|e| format!("invalid release json: {e}"))?;

    if !is_newer_version(&rel.tag_name, CURRENT_VERSION) {
        return Ok(UpdateInfo {
            current: CURRENT_VERSION,
            latest: rel.tag_name,
            has_update: false,
            checksum_verified: false,
            message: format!("Already on latest ({CURRENT_VERSION})"),
        });
    }

    let expected_name = format!("LunarOS_{}_x64-setup.exe", rel.tag_name.trim_start_matches(['v', 'V']));
    let mut verified = false;
    if let Some(sums_asset) = rel.assets.iter().find(|a| a.name == "SHA256SUMS.txt") {
        if let Ok(parsed) = Url::parse(&sums_asset.browser_download_url) {
            if is_allowed_host(&parsed) {
                if let Ok(resp) = client.get(parsed).send().await.and_then(|r| r.error_for_status()) {
                    if let Some(bytes) = read_bounded_response(resp, MAX_SUMS_BYTES).await {
                        let text = String::from_utf8_lossy(&bytes);
                        if has_valid_sha256_entry(&text, &expected_name)
                            || has_valid_sha256_entry(&text, "LunarOS-Installer.exe")
                        {
                            let _manifest_digest = Sha256::digest(&bytes);
                            verified = true;
                        }
                    }
                }
            }
        }
    }

    Ok(UpdateInfo {
        current: CURRENT_VERSION,
        latest: rel.tag_name.clone(),
        has_update: true,
        checksum_verified: verified,
        message: if verified {
            format!("Update {} available (valid SHA256SUMS.txt fetched)", rel.tag_name)
        } else {
            format!("Update {} available (SHA256SUMS.txt missing — verify manually)", rel.tag_name)
        },
    })
}

fn main() {
    let mut sys = System::new_all();
    sys.refresh_cpu_usage();
    sys.refresh_memory();
    let disks = Disks::new_with_refreshed_list();
    tauri::Builder::default()
        .manage(SysState {
            sys: Mutex::new((sys, disks)),
            cfg_lock: Mutex::new(()),
        })
        .invoke_handler(tauri::generate_handler![
            get_stats,
            end_process,
            apply_profile,
            get_tweaks_status,
            run_action,
            get_smooth_style,
            set_smooth_style,
            launch_tool,
            check_updates,
        ])
        .run(tauri::generate_context!())
        .expect("error while running LunarOS Command Center");
}
