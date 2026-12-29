import { useEffect, useRef, useState } from "react";
import { invoke } from "@tauri-apps/api/core";
import { getCurrentWindow } from "@tauri-apps/api/window";
import {
  Activity,
  Cpu,
  Download,
  ExternalLink,
  Gamepad2,
  Gauge,
  HardDrive,
  LayoutDashboard,
  Layers,
  ListChecks,
  MemoryStick,
  Minus,
  Palette,
  RefreshCw,
  ShieldCheck,
  Sparkles,
  Trash2,
  X,
  Zap,
} from "lucide-react";
import { Area, AreaChart, ResponsiveContainer, Tooltip, YAxis } from "recharts";
import logo from "./assets/logo.png";

type Page = "overview" | "processes" | "appearance" | "performance" | "apps";

interface TopProcess {
  pid: number;
  name: string;
  ram_mb: number;
  cpu: number;
  protected: boolean;
}

interface TweakStatus {
  label: string;
  on: boolean;
  detail: string;
}

interface ToolStatus {
  name: string;
  running: boolean;
  ram_mb: number;
}

interface Stats {
  cpu: number;
  ram_used_gb: number;
  ram_total_gb: number;
  ram_pct: number;
  disk_free_gb: number;
  disk_total_gb: number;
  disk_pct: number;
  process_count: number;
  smooth_mb: number;
  tools: ToolStatus[];
  top_processes: TopProcess[];
}

interface Sample {
  t: string;
  cpu: number;
  ram: number;
}

const navItems: { id: Page; label: string; icon: typeof LayoutDashboard }[] = [
  { id: "overview", label: "Overview", icon: LayoutDashboard },
  { id: "processes", label: "Processes", icon: ListChecks },
  { id: "appearance", label: "Appearance", icon: Palette },
  { id: "performance", label: "Performance", icon: Gauge },
  { id: "apps", label: "Apps & Tools", icon: Layers },
];

const appCards = [
  { id: "smooth", name: "Smooth Shell", desc: "Liquid Glass bar & Start", btn: "Restart" },
  { id: "argus", name: "Argus", desc: "Rust task manager (Ctrl+Shift+Esc)", btn: "Open" },
  { id: "files", name: "Files", desc: "Modern tabbed explorer (Win+E)", btn: "Open" },
  { id: "everything", name: "Everything", desc: "Instant NTFS search", btn: "Open" },
  { id: "windhawk", name: "Windhawk", desc: "Explorer & dialog styling", btn: "Open" },
  { id: "glazewm", name: "GlazeWM", desc: "Tiling WM (Alt+1..9)", btn: "Open" },
];

export default function App() {
  const [page, setPage] = useState<Page>("overview");
  const [stats, setStats] = useState<Stats | null>(null);
  const [history, setHistory] = useState<Sample[]>([]);
  const [log, setLog] = useState("Ready.");
  const [busy, setBusy] = useState(false);
  const [checkingUpdates, setCheckingUpdates] = useState(false);
  const [launchingTool, setLaunchingTool] = useState<string | null>(null);
  const [tint, setTint] = useState(0.3);
  const [speed, setSpeed] = useState<"relaxed" | "normal" | "snappy">("snappy");
  const [material, setMaterial] = useState<"liquid" | "classic">("liquid");
  const [analog, setAnalog] = useState(true);
  const [seconds, setSeconds] = useState(true);
  const [startAt, setStartAt] = useState<"middle" | "pill" | "button">("middle");
  const [tweaks, setTweaks] = useState<TweakStatus[]>([]);
  const [killingPid, setKillingPid] = useState<number | null>(null);
  const [logOpen, setLogOpen] = useState(false);
  const tintTimer = useRef<ReturnType<typeof setTimeout> | null>(null);

  const win = getCurrentWindow();

  const poll = async () => {
    try {
      const s = await invoke<Stats>("get_stats");
      setStats(s);
      const label = new Date().toLocaleTimeString([], { minute: "2-digit", second: "2-digit" });
      setHistory((prev) => [...prev.slice(-29), { t: label, cpu: s.cpu, ram: s.ram_pct }]);
    } catch (e) {
      setLog(String(e));
    }
  };

  useEffect(() => {
    let cancelled = false;
    let timer: ReturnType<typeof setTimeout> | undefined;
    invoke<{
      tint: number;
      speed: "relaxed" | "normal" | "snappy";
      material: "liquid" | "classic";
      analog: boolean;
      seconds: boolean;
      start_at: "middle" | "pill" | "button";
    }>("get_smooth_style")
      .then((st) => {
        if (!cancelled) {
          setTint(st.tint);
          setSpeed(st.speed);
          setMaterial(st.material);
          setAnalog(st.analog);
          setSeconds(st.seconds);
          setStartAt(st.start_at);
        }
      })
      .catch(() => {});
    const loop = async () => {
      if (cancelled) return;
      await poll();
      if (!cancelled) timer = setTimeout(loop, 1500);
    };
    loop();
    return () => {
      cancelled = true;
      if (timer) clearTimeout(timer);
      if (tintTimer.current) clearTimeout(tintTimer.current);
    };
  }, []);

  const loadTweaks = async () => {
    try {
      const list = await invoke<TweakStatus[]>("get_tweaks_status");
      setTweaks(list);
    } catch {}
  };

  useEffect(() => {
    if (page === "performance") void loadTweaks();
  }, [page]);

  const endProc = async (p: TopProcess) => {
    setKillingPid(p.pid);
    try {
      const res = await invoke<string>("end_process", { pid: p.pid, expectedName: p.name });
      setLog(res);
      await poll();
    } catch (e) {
      setLog(`Error: ${e}`);
    } finally {
      setKillingPid(null);
    }
  };

  const selectProfile = async (profile: "lite" | "balanced" | "full" | "gamer") => {
    setBusy(true);
    try {
      const res = await invoke<string>("apply_profile", { profile });
      setLog(res);
      const st = await invoke<{
        tint: number;
        speed: "relaxed" | "normal" | "snappy";
        material: "liquid" | "classic";
        analog: boolean;
        seconds: boolean;
        start_at: "middle" | "pill" | "button";
      }>("get_smooth_style");
      setTint(st.tint);
      setSpeed(st.speed);
      setMaterial(st.material);
      setAnalog(st.analog);
      setSeconds(st.seconds);
      setStartAt(st.start_at);
      await poll();
    } catch (e) {
      setLog(`Error: ${e}`);
    } finally {
      setBusy(false);
    }
  };

  const act = async (name: string) => {
    setBusy(true);
    try {
      const res = await invoke<string>("run_action", { action: name });
      setLog(res);
      await poll();
      if (page === "performance") void loadTweaks();
    } catch (e) {
      setLog(`Error: ${e}`);
    } finally {
      setBusy(false);
    }
  };

  const applyStyle = async (patch: {
    tint?: number;
    speed?: "relaxed" | "normal" | "snappy";
    material?: "liquid" | "classic";
    analog?: boolean;
    seconds?: boolean;
    start_at?: "middle" | "pill" | "button";
  }) => {
    const prev = { tint, speed, material, analog, seconds, startAt };
    const next = {
      tint: patch.tint ?? tint,
      speed: patch.speed ?? speed,
      material: patch.material ?? material,
      analog: patch.analog ?? analog,
      seconds: patch.seconds ?? seconds,
      startAt: patch.start_at ?? startAt,
    };
    setTint(next.tint);
    setSpeed(next.speed);
    setMaterial(next.material);
    setAnalog(next.analog);
    setSeconds(next.seconds);
    setStartAt(next.startAt);
    try {
      const res = await invoke<string>("set_smooth_style", {
        tint: next.tint,
        speed: next.speed,
        material: next.material,
        analog: next.analog,
        seconds: next.seconds,
        startAt: next.startAt,
      });
      setLog(res);
    } catch (e) {
      setTint(prev.tint);
      setSpeed(prev.speed);
      setMaterial(prev.material);
      setAnalog(prev.analog);
      setSeconds(prev.seconds);
      setStartAt(prev.startAt);
      setLog(`Error: ${e}`);
    }
  };

  const onTintSlide = (val: number) => {
    setTint(val);
    if (tintTimer.current) clearTimeout(tintTimer.current);
    tintTimer.current = setTimeout(() => {
      void applyStyle({ tint: val });
    }, 150);
  };

  const launch = async (tool: string) => {
    if (launchingTool) return;
    setLaunchingTool(tool);
    try {
      const res = await invoke<string>("launch_tool", { tool });
      setLog(res);
      await poll();
    } catch (e) {
      setLog(`Error: ${e}`);
    } finally {
      setLaunchingTool(null);
    }
  };

  const checkUpdates = async () => {
    setCheckingUpdates(true);
    try {
      const info = await invoke<{ message: string }>("check_updates");
      setLog(info.message);
    } catch (e) {
      setLog(`Update error: ${e}`);
    } finally {
      setCheckingUpdates(false);
    }
  };

  return (
    <div className="h-screen w-screen p-2.5">
      <div className="h-full w-full rounded-2xl bg-obsidian/95 border border-line/90 shadow-2xl flex overflow-hidden">
        {/* Sidebar */}
        <aside className="w-56 bg-surface border-r border-line flex flex-col p-4">
          <div data-tauri-drag-region className="flex items-center gap-3 px-1 pb-6 cursor-grab">
            <img src={logo} alt="LunarOS" className="w-9 h-9 rounded-xl shadow-md" />
            <div>
              <div className="text-[15px] font-bold tracking-tight text-white">LunarOS</div>
              <div className="text-[11px] font-medium text-accent">v2.0.0 · native</div>
            </div>
          </div>

          <nav className="flex-1 space-y-1">
            {navItems.map(({ id, label, icon: Icon }) => {
              const active = page === id;
              return (
                <button
                  key={id}
                  onClick={() => setPage(id)}
                  className={`w-full flex items-center gap-3 px-3 py-2.5 rounded-xl text-[13px] transition-all ${
                    active
                      ? "bg-[#192338] text-white font-semibold border border-[#2a3b5e]"
                      : "text-slate-400 hover:text-slate-200 hover:bg-[#131a29] border border-transparent"
                  }`}
                >
                  <Icon className={`w-4 h-4 ${active ? "text-accent" : "text-slate-500"}`} />
                  {label}
                </button>
              );
            })}
          </nav>

          <div className="rounded-xl bg-card border border-line p-3 space-y-1">
            <div className="flex items-center gap-2 text-[11px] font-medium text-emerald-400">
              <ShieldCheck className="w-3.5 h-3.5" />
              Anti-cheat safe
            </div>
            <div className="text-[10.5px] text-slate-500">
              {stats ? `${stats.process_count} active processes` : "Connecting..."}
            </div>
          </div>
        </aside>

        {/* Main Panel */}
        <main className="flex-1 flex flex-col min-w-0">
          {/* Custom Title Bar */}
          <header
            data-tauri-drag-region
            className="h-12 px-6 flex items-center justify-between border-b border-line/70 shrink-0"
          >
            <span className="text-[13.5px] font-semibold text-slate-200 capitalize">
              {navItems.find((n) => n.id === page)?.label}
            </span>
            <div className="flex items-center gap-2">
              <button
                onClick={checkUpdates}
                disabled={checkingUpdates}
                className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg bg-card border border-line hover:border-accent/70 text-[11.5px] font-medium text-slate-300 transition disabled:opacity-50"
              >
                <Download className="w-3.5 h-3.5" />
                Updates
              </button>
              <button
                onClick={() => win.minimize()}
                className="w-8 h-7 rounded-lg flex items-center justify-center text-slate-400 hover:bg-slate-800 hover:text-white transition"
              >
                <Minus className="w-3.5 h-3.5" />
              </button>
              <button
                onClick={() => win.close()}
                className="w-8 h-7 rounded-lg flex items-center justify-center text-slate-400 hover:bg-rose-500/20 hover:text-rose-300 transition"
              >
                <X className="w-3.5 h-3.5" />
              </button>
            </div>
          </header>

          {/* Content */}
          <div className="flex-1 overflow-y-auto p-6 space-y-5">
            {page === "overview" && (
              <>
                {/* Metric Cards */}
                <div className="grid grid-cols-4 gap-3">
                  {[
                    { label: "CPU", val: `${stats?.cpu ?? "--"}%`, pct: stats?.cpu ?? 0, icon: Cpu, color: "bg-accent" },
                    {
                      label: "RAM",
                      val: stats ? `${stats.ram_used_gb} / ${stats.ram_total_gb} GB` : "--",
                      pct: stats?.ram_pct ?? 0,
                      icon: MemoryStick,
                      color: "bg-indigo-400",
                    },
                    { label: "C:\\ FREE", val: stats ? `${stats.disk_free_gb} GB` : "--", pct: stats?.disk_pct ?? 0, icon: HardDrive, color: "bg-sky-400" },
                    { label: "SMOOTH", val: stats ? `${stats.smooth_mb} MB` : "--", pct: Math.min(100, ((stats?.smooth_mb ?? 0) / 250) * 100), icon: Sparkles, color: "bg-emerald-400" },
                  ].map((m) => (
                    <div key={m.label} className="rounded-xl bg-card border border-line p-4 space-y-2.5">
                      <div className="flex items-center justify-between text-[11px] font-medium text-slate-400">
                        <span>{m.label}</span>
                        <m.icon className="w-3.5 h-3.5 text-slate-500" />
                      </div>
                      <div className="text-[20px] font-bold tracking-tight text-white truncate">{m.val}</div>
                      <div className="h-1.5 w-full rounded-full bg-slate-800 overflow-hidden">
                        <div className={`h-full rounded-full transition-all duration-500 ${m.color}`} style={{ width: `${Number.isFinite(m.pct) ? Math.min(100, Math.max(0, m.pct)) : 0}%` }} />
                      </div>
                    </div>
                  ))}
                </div>

                {/* Live Chart */}
                <div className="rounded-xl bg-card border border-line p-4">
                  <div className="flex items-center justify-between mb-3">
                    <div className="flex items-center gap-2 text-[12.5px] font-semibold text-slate-200">
                      <Activity className="w-4 h-4 text-accent" />
                      Live CPU & RAM
                    </div>
                    <div className="flex items-center gap-4 text-[11px] text-slate-400">
                      <span className="flex items-center gap-1.5"><span className="w-2 h-2 rounded-full bg-accent" />CPU %</span>
                      <span className="flex items-center gap-1.5"><span className="w-2 h-2 rounded-full bg-indigo-400" />RAM %</span>
                    </div>
                  </div>
                  <div className="h-36 w-full">
                    <ResponsiveContainer width="100%" height="100%">
                      <AreaChart data={history}>
                        <defs>
                          <linearGradient id="cpuG" x1="0" y1="0" x2="0" y2="1">
                            <stop offset="0%" stopColor="#6094f1" stopOpacity={0.35} />
                            <stop offset="100%" stopColor="#6094f1" stopOpacity={0} />
                          </linearGradient>
                          <linearGradient id="ramG" x1="0" y1="0" x2="0" y2="1">
                            <stop offset="0%" stopColor="#818cf8" stopOpacity={0.25} />
                            <stop offset="100%" stopColor="#818cf8" stopOpacity={0} />
                          </linearGradient>
                        </defs>
                        <YAxis domain={[0, 100]} hide />
                        <Tooltip
                          contentStyle={{ background: "#0d111b", border: "1px solid #1d273b", borderRadius: 10, fontSize: 12 }}
                        />
                        <Area type="monotone" dataKey="cpu" stroke="#6094f1" strokeWidth={2} fill="url(#cpuG)" isAnimationActive={false} />
                        <Area type="monotone" dataKey="ram" stroke="#818cf8" strokeWidth={2} fill="url(#ramG)" isAnimationActive={false} />
                      </AreaChart>
                    </ResponsiveContainer>
                  </div>
                </div>

                {/* Game Mode Hero */}
                <div className="rounded-xl bg-gradient-to-r from-[#121c33] to-[#111725] border border-[#263a61] p-5 flex items-center justify-between gap-4">
                  <div className="flex items-center gap-4">
                    <div className="w-11 h-11 rounded-xl bg-accent/15 border border-accent/30 flex items-center justify-center">
                      <Gamepad2 className="w-5 h-5 text-accent" />
                    </div>
                    <div>
                      <div className="text-[15px] font-semibold text-white">Game Mode</div>
                      <div className="text-[12px] text-slate-400">Pause Wallpaper Engine and switch to High Performance for cleaner frame times.</div>
                    </div>
                  </div>
                  <div className="flex items-center gap-2 shrink-0">
                    <button
                      onClick={() => act("game-on")}
                      disabled={busy}
                      className="px-4 py-2 rounded-xl bg-accent hover:bg-blue-400 text-slate-950 font-semibold text-[12.5px] transition"
                    >
                      Turn ON
                    </button>
                    <button
                      onClick={() => act("game-off")}
                      disabled={busy}
                      className="px-4 py-2 rounded-xl bg-card border border-line hover:border-slate-500 text-slate-200 font-semibold text-[12.5px] transition"
                    >
                      Turn OFF
                    </button>
                  </div>
                </div>

                {/* Profile Switcher */}
                <div className="rounded-xl bg-card border border-line p-4 flex items-center justify-between gap-4">
                  <div>
                    <div className="text-[13px] font-semibold text-white">Desktop Profile</div>
                    <div className="text-[11px] text-slate-400">One-click Smooth glass & performance preset</div>
                  </div>
                  <div className="flex items-center gap-2 shrink-0">
                    {(["lite", "balanced", "full", "gamer"] as const).map((p) => (
                      <button
                        key={p}
                        onClick={() => selectProfile(p)}
                        disabled={busy}
                        className="px-3.5 py-1.5 rounded-lg bg-surface border border-line hover:border-accent text-[12px] font-semibold capitalize text-slate-200 transition disabled:opacity-50"
                      >
                        {p}
                      </button>
                    ))}
                  </div>
                </div>

                {/* Running Stack Pills */}
                <div className="grid grid-cols-6 gap-2.5">
                  {(stats?.tools ?? []).map((t) => (
                    <div key={t.name} className="rounded-xl bg-card border border-line px-3 py-2.5 flex flex-col gap-1">
                      <div className="flex items-center justify-between">
                        <span className="text-[11.5px] font-semibold text-slate-200">{t.name}</span>
                        <span className={`w-2 h-2 rounded-full ${t.running ? "bg-emerald-400" : "bg-slate-600"}`} />
                      </div>
                      <span className="text-[10.5px] text-slate-500">{t.running ? `${t.ram_mb} MB` : "off"}</span>
                    </div>
                  ))}
                </div>
              </>
            )}

            {page === "processes" && (
              <div className="space-y-3.5">
                <div className="flex items-center justify-between">
                  <div>
                    <div className="text-[14.5px] font-semibold text-white">Top Processes by RAM</div>
                    <div className="text-[11.5px] text-slate-400">Live snapshot of the 18 heaviest apps · system & security processes are protected</div>
                  </div>
                  <button
                    onClick={() => launch("argus")}
                    disabled={launchingTool !== null}
                    className="flex items-center gap-1.5 px-3.5 py-2 rounded-xl bg-accent hover:bg-blue-400 text-slate-950 text-[12px] font-semibold transition shrink-0 disabled:opacity-50"
                  >
                    Open full Argus
                    <ExternalLink className="w-3.5 h-3.5" />
                  </button>
                </div>

                <div className="rounded-xl bg-card border border-line overflow-hidden">
                  <table className="w-full text-left text-[12px]">
                    <thead className="bg-surface border-b border-line text-[10.5px] uppercase tracking-wider text-slate-400">
                      <tr>
                        <th className="px-4 py-2.5 font-semibold">Process</th>
                        <th className="px-3 py-2.5 font-semibold">PID</th>
                        <th className="px-3 py-2.5 font-semibold text-right">RAM</th>
                        <th className="px-3 py-2.5 font-semibold text-right">CPU</th>
                        <th className="px-4 py-2.5 font-semibold text-right">Action</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-line/60">
                      {(stats?.top_processes ?? []).map((p) => (
                        <tr key={p.pid} className="hover:bg-surface/60 transition">
                          <td className="px-4 py-2 font-medium text-slate-200 truncate max-w-[220px]">{p.name}</td>
                          <td className="px-3 py-2 font-mono text-slate-500">{p.pid}</td>
                          <td className="px-3 py-2 font-mono text-right text-slate-200">{p.ram_mb} MB</td>
                          <td className="px-3 py-2 font-mono text-right text-slate-400">{p.cpu}%</td>
                          <td className="px-4 py-2 text-right">
                            {p.protected ? (
                              <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-md bg-emerald-500/10 border border-emerald-500/20 text-[10.5px] text-emerald-400">
                                <ShieldCheck className="w-3 h-3" />
                                Protected
                              </span>
                            ) : (
                              <button
                                onClick={() => endProc(p)}
                                disabled={killingPid !== null}
                                className="px-2.5 py-1 rounded-lg bg-surface border border-line hover:border-rose-400 hover:text-rose-300 text-[11px] font-semibold text-slate-300 transition disabled:opacity-50"
                              >
                                End
                              </button>
                            )}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </div>
            )}

            {page === "appearance" && (
              <div className="space-y-4">
                <div className="rounded-xl bg-card border border-line p-5 space-y-3">
                  <div className="flex items-center justify-between">
                    <div>
                      <div className="text-[15px] font-semibold text-white">Liquid Glass Tint</div>
                      <div className="text-[12px] text-slate-400">Lower = clearer real glass. Written atomically to Smooth.</div>
                    </div>
                    <span className="px-3 py-1 rounded-lg bg-surface border border-line text-[12.5px] font-semibold text-accent">
                      {tint.toFixed(2)}
                    </span>
                  </div>
                  <input
                    type="range"
                    min={0.3}
                    max={0.95}
                    step={0.05}
                    value={tint}
                    onChange={(e) => onTintSlide(parseFloat(e.target.value))}
                    className="w-full"
                  />
                </div>

                <div className="grid grid-cols-2 gap-3.5">
                  <div className="rounded-xl bg-card border border-line p-5 space-y-3">
                    <div className="text-[14.5px] font-semibold text-white">Glass Material</div>
                    <div className="grid grid-cols-2 gap-2">
                      {(["liquid", "classic"] as const).map((m) => (
                        <button
                          key={m}
                          onClick={() => applyStyle({ material: m })}
                          className={`py-2 rounded-xl text-[12.5px] font-semibold capitalize border transition ${
                            material === m
                              ? "bg-accent text-slate-950 border-accent"
                              : "bg-surface border-line text-slate-300 hover:border-slate-500"
                          }`}
                        >
                          {m}
                        </button>
                      ))}
                    </div>
                  </div>

                  <div className="rounded-xl bg-card border border-line p-5 space-y-3">
                    <div className="flex items-center justify-between">
                      <div className="text-[14.5px] font-semibold text-white">Taskbar Clock</div>
                      <button
                        onClick={() => applyStyle({ seconds: !seconds })}
                        className={`px-2.5 py-1 rounded-lg text-[11px] font-semibold border transition ${
                          seconds
                            ? "bg-accent/15 text-accent border-accent/40"
                            : "bg-surface text-slate-400 border-line"
                        }`}
                      >
                        Seconds {seconds ? "ON" : "OFF"}
                      </button>
                    </div>
                    <div className="grid grid-cols-2 gap-2">
                      {([
                        { id: true, label: "Analog" },
                        { id: false, label: "Digital" },
                      ] as const).map((opt) => (
                        <button
                          key={opt.label}
                          onClick={() => applyStyle({ analog: opt.id })}
                          className={`py-2 rounded-xl text-[12.5px] font-semibold border transition ${
                            analog === opt.id
                              ? "bg-accent text-slate-950 border-accent"
                              : "bg-surface border-line text-slate-300 hover:border-slate-500"
                          }`}
                        >
                          {opt.label}
                        </button>
                      ))}
                    </div>
                  </div>
                </div>

                <div className="rounded-xl bg-card border border-line p-5 space-y-3">
                  <div className="text-[15px] font-semibold text-white">Animation Speed</div>
                  <div className="grid grid-cols-3 gap-2.5">
                    {(["relaxed", "normal", "snappy"] as const).map((s) => (
                      <button
                        key={s}
                        onClick={() => applyStyle({ speed: s })}
                        className={`py-2.5 rounded-xl text-[13px] font-semibold capitalize border transition ${
                          speed === s
                            ? "bg-accent text-slate-950 border-accent"
                            : "bg-surface border-line text-slate-300 hover:border-slate-500"
                        }`}
                      >
                        {s}
                      </button>
                    ))}
                  </div>
                </div>

                <div className="rounded-xl bg-card border border-line p-5 space-y-3">
                  <div className="text-[15px] font-semibold text-white">Apps / Start Sheet Position</div>
                  <div className="grid grid-cols-3 gap-2.5">
                    {([
                      { id: "middle", label: "Centered above bar" },
                      { id: "button", label: "At Start button" },
                      { id: "pill", label: "Inside Pill" },
                    ] as const).map((p) => (
                      <button
                        key={p.id}
                        onClick={() => applyStyle({ start_at: p.id })}
                        className={`py-2.5 rounded-xl text-[12.5px] font-semibold border transition ${
                          startAt === p.id
                            ? "bg-accent text-slate-950 border-accent"
                            : "bg-surface border-line text-slate-300 hover:border-slate-500"
                        }`}
                      >
                        {p.label}
                      </button>
                    ))}
                  </div>
                </div>

                <div className="rounded-xl bg-card border border-line p-5 flex items-center justify-between">
                  <div>
                    <div className="text-[15px] font-semibold text-white">Wallpaper Accent Sync</div>
                    <div className="text-[12px] text-slate-400">Match Windows DWM, GlazeWM, and Terminal to Wallpaper Engine.</div>
                  </div>
                  <button
                    onClick={() => act("sync-color")}
                    disabled={busy}
                    className="flex items-center gap-2 px-4 py-2 rounded-xl bg-accent hover:bg-blue-400 text-slate-950 font-semibold text-[12.5px] transition"
                  >
                    <Palette className="w-4 h-4" />
                    Sync now
                  </button>
                </div>
              </div>
            )}

            {page === "performance" && (
              <div className="space-y-4">
                <div className="rounded-xl bg-card border border-line p-4 space-y-2.5">
                  <div className="flex items-center justify-between">
                    <div className="text-[13.5px] font-semibold text-white">Active Windows & Shell Tweaks</div>
                    <button
                      onClick={loadTweaks}
                      className="text-[11px] text-accent hover:underline"
                    >
                      Refresh
                    </button>
                  </div>
                  <div className="grid grid-cols-2 gap-2.5">
                    {tweaks.map((tw) => (
                      <div key={tw.label} className="rounded-lg bg-surface border border-line px-3 py-2 flex items-center justify-between gap-2">
                        <div className="min-w-0">
                          <div className="text-[12px] font-semibold text-slate-200 truncate">{tw.label}</div>
                          <div className="text-[10.5px] text-slate-500 truncate">{tw.detail}</div>
                        </div>
                        <span
                          className={`px-2 py-0.5 rounded-md text-[10.5px] font-semibold shrink-0 ${
                            tw.on
                              ? "bg-emerald-500/15 text-emerald-400 border border-emerald-500/30"
                              : "bg-slate-800 text-slate-400 border border-slate-700"
                          }`}
                        >
                          {tw.on ? "ON" : "OFF"}
                        </span>
                      </div>
                    ))}
                  </div>
                </div>

                <div className="grid grid-cols-2 gap-3.5">
                  {[
                    { id: "clean", title: "Clean Temp & Logs", desc: "Clear %TEMP% and stale Smooth logs safely.", icon: Trash2 },
                    { id: "benchmark", title: "Save Benchmark", desc: "Write RAM, disk, and process snapshot to JSON.", icon: Activity },
                    { id: "anim-fast", title: "Instant Menus (0ms)", desc: "Remove Windows MenuShowDelay lag.", icon: Zap },
                    { id: "startup-audit", title: "Startup Audit", desc: "Inspect autostart apps ranked by RAM.", icon: RefreshCw },
                  ].map((c) => (
                    <div key={c.id} className="rounded-xl bg-card border border-line p-5 flex flex-col justify-between gap-4">
                      <div className="space-y-2">
                        <c.icon className="w-5 h-5 text-accent" />
                        <div className="text-[15px] font-semibold text-white">{c.title}</div>
                        <div className="text-[12px] text-slate-400">{c.desc}</div>
                      </div>
                      <button
                        onClick={() => act(c.id)}
                        disabled={busy}
                        className="w-full py-2 rounded-xl bg-surface border border-line hover:border-accent text-[12.5px] font-semibold text-slate-200 transition"
                      >
                        Run
                      </button>
                    </div>
                  ))}
                </div>
              </div>
            )}

            {page === "apps" && (
              <div className="grid grid-cols-2 gap-3.5">
                {appCards.map((a) => (
                  <div key={a.id} className="rounded-xl bg-card border border-line p-4 flex items-center justify-between gap-3">
                    <div>
                      <div className="text-[14.5px] font-semibold text-white">{a.name}</div>
                      <div className="text-[11.5px] text-slate-400">{a.desc}</div>
                    </div>
                    <button
                      onClick={() => launch(a.id)}
                      disabled={launchingTool !== null}
                      className="flex items-center gap-1.5 px-3.5 py-2 rounded-xl bg-surface border border-line hover:border-accent text-[12px] font-semibold text-slate-200 transition shrink-0 disabled:opacity-50"
                    >
                      {a.btn}
                      <ExternalLink className="w-3.5 h-3.5" />
                    </button>
                  </div>
                ))}
              </div>
            )}
          </div>

          {/* Footer Log (click to expand multi-line output) */}
          {logOpen && (
            <div className="max-h-40 overflow-y-auto px-6 py-3 bg-[#0a0e17] border-t border-line text-[11px] font-mono text-slate-300 whitespace-pre-wrap shrink-0">
              {log}
            </div>
          )}
          <button
            type="button"
            onClick={() => setLogOpen((o) => !o)}
            className="h-9 px-6 bg-surface border-t border-line flex items-center justify-between text-[11px] font-mono text-slate-400 hover:text-slate-200 transition shrink-0 text-left"
          >
            <span className="truncate pr-4">{log.split(/\r?\n/)[0]}</span>
            <span className="text-[10px] text-slate-500 shrink-0">{logOpen ? "hide log" : "expand log"}</span>
          </button>
        </main>
      </div>
    </div>
  );
}
