import { useEffect, useState } from "react";
import {
  Check,
  Code2,
  Compass,
  Eye,
  EyeOff,
  Layers,
  MousePointerClick,
  Palette,
  Pencil,
  Plus,
  RefreshCw,
  Settings,
  SlidersHorizontal,
  Sparkles,
  Trash2,
  X,
} from "lucide-react";
import { chronixApi, DEFAULT_CONFIG, isTauriRuntime } from "./api";
import { ClockPreview } from "./components/ClockPreview";
import { InspectorPanel } from "./components/InspectorPanel";
import { FAMOUS_SKINS, SkinPreset } from "./skins";
import { BUILT_IN_THEMES } from "./themes";
import {
  ChronixConfig,
  SystemMetricsSnapshot,
  WallpaperPalette,
  WidgetInstance,
  WidgetKind,
  WidgetTypeDescriptor,
} from "./types";

type NavSection = "overview" | "widgets" | "skins" | "customize" | "settings";

function formatNetRate(bytesPerSec: number): string {
  if (bytesPerSec >= 1_048_576) return `${(bytesPerSec / 1_048_576).toFixed(1)} MB/s`;
  return `${Math.round(bytesPerSec / 1024)} KB/s`;
}

export function App() {
  const [nav, setNav] = useState<NavSection>("overview");
  const [config, setConfig] = useState<ChronixConfig>(DEFAULT_CONFIG);
  const [catalog, setCatalog] = useState<WidgetTypeDescriptor[]>([]);
  const [configPath, setConfigPath] = useState("~/Library/Application Support/Chronix/config.json");
  const [selectedId, setSelectedId] = useState<string>(DEFAULT_CONFIG.widgets[0].id);
  const [statusNote, setStatusNote] = useState<string | null>(null);
  const [wallpaperPalette, setWallpaperPalette] = useState<WallpaperPalette | null>(null);
  const [metrics, setMetrics] = useState<SystemMetricsSnapshot | null>(null);
  const [renamingId, setRenamingId] = useState<string | null>(null);
  const [renameDraft, setRenameDraft] = useState("");
  const tauriLive = isTauriRuntime();

  useEffect(() => {
    void (async () => {
      try {
        const [loaded, path, list] = await Promise.all([
          chronixApi.getConfig(),
          chronixApi.getConfigPath(),
          chronixApi.getCatalog(),
        ]);
        setConfig(loaded);
        setConfigPath(path);
        setCatalog(list);
        if (loaded.widgets.length > 0) setSelectedId(loaded.widgets[0].id);
      } catch (err) {
        setStatusNote(`Load error: ${String(err)}`);
      }
      if (isTauriRuntime()) {
        try {
          const snap = await chronixApi.getSystemMetrics();
          if (snap) setMetrics(snap);
        } catch {
          // Helper binary may not be built yet.
        }
      }
    })();

    if (!isTauriRuntime()) return;
    const interval = setInterval(() => {
      void chronixApi
        .getSystemMetrics()
        .then((snap) => {
          if (snap) setMetrics(snap);
        })
        .catch(() => {});
    }, 2500);
    return () => clearInterval(interval);
  }, []);

  const selectedWidget =
    config.widgets.find((w) => w.id === selectedId) ?? config.widgets[0] ?? DEFAULT_CONFIG.widgets[0];

  const notify = (msg: string) => {
    setStatusNote(msg);
    setTimeout(() => setStatusNote(null), 2400);
  };

  const commitWidget = async (updated: WidgetInstance) => {
    setConfig((prev) => ({
      ...prev,
      widgets: prev.widgets.map((w) => (w.id === updated.id ? updated : w)),
    }));
    const persisted = await chronixApi.upsertWidget(updated);
    if (persisted) setConfig(persisted);
  };

  const commitRename = async (widget: WidgetInstance, nextName: string) => {
    const trimmed = nextName.trim();
    setRenamingId(null);
    if (!trimmed || trimmed === widget.name) return;
    await commitWidget({ ...widget, name: trimmed });
    notify(`Renamed to "${trimmed}"`);
  };

  const addWidgetKind = async (kind: WidgetKind, label: string) => {
    const persisted = await chronixApi.addWidgetByKind(kind, label);
    if (persisted) {
      setConfig(persisted);
      const last = persisted.widgets[persisted.widgets.length - 1];
      if (last) setSelectedId(last.id);
      notify(`Added ${label}`);
      return;
    }
    notify(`Launch via Tauri to add ${label}`);
  };

  const removeWidget = async (id: string) => {
    if (config.widgets.length <= 1) return;
    const persisted = await chronixApi.removeWidget(id);
    if (persisted) {
      setConfig(persisted);
      if (selectedId === id && persisted.widgets[0]) setSelectedId(persisted.widgets[0].id);
      notify("Widget removed");
      return;
    }
    setConfig((prev) => {
      const remaining = prev.widgets.filter((w) => w.id !== id);
      if (selectedId === id && remaining[0]) setSelectedId(remaining[0].id);
      return { ...prev, widgets: remaining };
    });
  };

  const applyTheme = async (themeId: string) => {
    const theme = BUILT_IN_THEMES.find((t) => t.id === themeId);
    if (!theme) return;
    const persisted = await chronixApi.applyTheme(theme.id, theme.appearance);
    if (persisted) {
      setConfig(persisted);
      notify(`Applied ${theme.name}`);
      return;
    }
    setConfig((prev) => ({
      ...prev,
      activeThemeId: theme.id,
      widgets: prev.widgets.map((w) => ({ ...w, appearance: { ...theme.appearance } })),
    }));
    notify(`Applied ${theme.name} (preview)`);
  };

  const applySkin = async (skin: SkinPreset) => {
    const targetClock =
      selectedWidget.kind === "clock"
        ? selectedWidget
        : config.widgets.find((w) => w.kind === "clock");

    if (!targetClock) {
      const created = await chronixApi.addClockWidget(`${skin.name} Clock`);
      const base = created?.widgets.find((w) => w.kind === "clock") ?? {
        ...DEFAULT_CONFIG.widgets[0],
        id: `clock-${skin.skinStyle}`,
        name: `${skin.name} Clock`,
      };
      const updated: WidgetInstance = {
        ...base,
        kind: "clock",
        name: `${skin.name} Clock`,
        enabled: true,
        position: { ...base.position, x: 380, y: 120, width: skin.recommendedWidth, height: skin.recommendedHeight },
        appearance: { ...skin.appearance },
        clock: {
          ...(base.clock ?? DEFAULT_CONFIG.widgets[0].clock!),
          mode: "digital",
          skinStyle: skin.skinStyle,
          use24Hour: skin.use24Hour,
          showDay: true,
          showDate: true,
          dateFormat: skin.dateFormat,
        },
      };
      await commitWidget(updated);
      setSelectedId(updated.id);
      notify(`Created ${skin.name} Clock`);
      return;
    }

    const updated: WidgetInstance = {
      ...targetClock,
      kind: "clock",
      enabled: true,
      position: { ...targetClock.position, width: skin.recommendedWidth, height: skin.recommendedHeight },
      appearance: { ...skin.appearance },
      clock: {
        ...(targetClock.clock ?? DEFAULT_CONFIG.widgets[0].clock!),
        mode: "digital",
        skinStyle: skin.skinStyle,
        use24Hour: skin.use24Hour,
        showDay: true,
        showDate: true,
        dateFormat: skin.dateFormat,
      },
    };
    await commitWidget(updated);
    setSelectedId(updated.id);
    notify(`Applied ${skin.name}`);
  };

  const matchWallpaper = async () => {
    try {
      const palette = await chronixApi.sampleWallpaperPalette();
      if (!palette) {
        notify("Launch via Tauri to sample wallpaper");
        return;
      }
      setWallpaperPalette(palette);
      await commitWidget({
        ...selectedWidget,
        appearance: {
          ...selectedWidget.appearance,
          textColor: palette.textColor,
          secondaryColor: palette.secondaryColor,
          accentColor: palette.accentColor,
          backgroundColor: palette.backgroundColor,
          borderColor: palette.borderColor,
          adaptiveWallpaper: true,
        },
      });
      notify(palette.sampledSuccessfully ? "Matched wallpaper colors" : "Applied contrast fallback");
    } catch (err) {
      notify(`Wallpaper error: ${String(err)}`);
    }
  };

  const refreshMetrics = async () => {
    try {
      const snap = await chronixApi.getSystemMetrics();
      if (snap) setMetrics(snap);
    } catch (err) {
      notify(`Metrics error: ${String(err)}`);
    }
  };

  const navItems: { id: NavSection; label: string; icon: typeof Compass }[] = [
    { id: "overview", label: "Overview", icon: Compass },
    { id: "widgets", label: "Widgets", icon: Layers },
    { id: "skins", label: "Skins", icon: Palette },
    { id: "customize", label: "Customize", icon: SlidersHorizontal },
    { id: "settings", label: "Settings", icon: Settings },
  ];

  return (
    <div className="flex h-full bg-[#0B0C0E] text-zinc-100">
      {/* Sidebar */}
      <aside className="hairline-r flex w-[212px] shrink-0 flex-col bg-[#101216]">
        <div className="tauri-drag-region flex h-12 items-center gap-2 px-4">
          <div className="h-2 w-2 rounded-full bg-sky-400" />
          <span className="text-[13px] font-semibold tracking-tight text-white">Chronix</span>
          <span className="ml-auto text-[10px] font-medium text-zinc-500">0.1.0</span>
        </div>

        <nav className="flex-1 space-y-0.5 px-2.5 py-2">
          {navItems.map((item) => {
            const Icon = item.icon;
            const active = nav === item.id;
            return (
              <button
                key={item.id}
                onClick={() => setNav(item.id)}
                className={`flex w-full items-center gap-2.5 rounded-lg px-2.5 py-[7px] text-[13px] transition ${
                  active
                    ? "bg-white/[0.08] font-medium text-white"
                    : "font-normal text-zinc-400 hover:bg-white/[0.04] hover:text-zinc-200"
                }`}
              >
                <Icon className={`h-4 w-4 ${active ? "text-sky-400" : "opacity-70"}`} />
                {item.label}
              </button>
            );
          })}
        </nav>

        <div className="hairline-t space-y-1 px-4 py-3 text-[11px]">
          <div className="flex items-center justify-between text-zinc-400">
            <span>Desktop</span>
            <span className="inline-flex items-center gap-1.5">
              <span className={`h-1.5 w-1.5 rounded-full ${tauriLive ? "bg-emerald-400" : "bg-amber-400"}`} />
              <span className="text-zinc-300">{tauriLive ? "Connected" : "Preview"}</span>
            </span>
          </div>
          <div className="text-[10px] text-zinc-600">Built by Jaiki-839</div>
        </div>
      </aside>

      {/* Main Content */}
      {nav === "customize" ? (
        <div className="flex flex-1 overflow-hidden">
          {/* Sticky Live Preview Canvas */}
          <div className="flex flex-1 flex-col overflow-hidden">
            <header className="hairline-b flex h-12 shrink-0 items-center justify-between px-5">
              <div className="flex items-center gap-2.5">
                <select
                  value={selectedWidget.id}
                  onChange={(e) => setSelectedId(e.target.value)}
                  className="studio-select text-[12px] font-medium"
                >
                  {config.widgets.map((w) => (
                    <option key={w.id} value={w.id}>
                      {w.name}
                    </option>
                  ))}
                </select>
                <span className="rounded bg-white/[0.06] px-1.5 py-0.5 text-[10px] uppercase text-zinc-400">
                  {selectedWidget.kind}
                </span>
              </div>
              <div className="flex items-center gap-1.5">
                <button
                  onClick={() => void matchWallpaper()}
                  className="inline-flex items-center gap-1.5 rounded-md border border-white/[0.08] bg-white/[0.04] px-2.5 py-1 text-[11px] font-medium text-zinc-200 transition hover:bg-white/[0.08]"
                >
                  <Sparkles className="h-3 w-3 text-sky-400" /> Match Wallpaper
                </button>
                <button
                  onClick={() =>
                    void commitWidget({ ...selectedWidget, enabled: !selectedWidget.enabled })
                  }
                  title="Toggle visibility"
                  className="rounded-md border border-white/[0.08] bg-white/[0.04] p-1.5 text-zinc-300 transition hover:bg-white/[0.08]"
                >
                  {selectedWidget.enabled ? <Eye className="h-3.5 w-3.5" /> : <EyeOff className="h-3.5 w-3.5 opacity-50" />}
                </button>
              </div>
            </header>

            <div className="flex flex-1 flex-col items-center justify-center overflow-y-auto p-6">
              <div className="w-full max-w-2xl">
                <ClockPreview widget={selectedWidget} metrics={metrics} />
                <div className="mt-3 flex items-center justify-between px-1 text-[11px] text-zinc-500">
                  <span>
                    {selectedWidget.appearance.fontFamily} · {selectedWidget.appearance.backgroundOpacity === 0 ? "Transparent" : `${Math.round(selectedWidget.appearance.backgroundOpacity * 100)}% glass`}
                    {selectedWidget.appearance.enable3d ? " · 3D" : ""}
                    {selectedWidget.appearance.animation && selectedWidget.appearance.animation !== "none" ? ` · ${selectedWidget.appearance.animation.replace("_", " ")}` : ""}
                  </span>
                  <span className="font-mono tabular-nums">
                    {Math.round(selectedWidget.position.width)}×{Math.round(selectedWidget.position.height)}
                  </span>
                </div>
              </div>
            </div>
          </div>

          <InspectorPanel
            widget={selectedWidget}
            canDelete={config.widgets.length > 1}
            wallpaperPalette={wallpaperPalette}
            onChange={(updated) => void commitWidget(updated)}
            onNotify={notify}
            onMatchWallpaper={() => void matchWallpaper()}
            onDelete={() => void removeWidget(selectedWidget.id)}
          />
        </div>
      ) : (
        <main className="flex-1 overflow-y-auto px-8 py-7">
          <div className="mx-auto max-w-4xl space-y-6">
            {!tauriLive && (
              <div className="rounded-lg border border-amber-400/20 bg-amber-400/[0.06] px-3.5 py-2 text-[12px] text-amber-200/90">
                Browser preview mode. Run <code className="font-mono">npm run tauri:dev</code> to sync live with macOS desktop widgets.
              </div>
            )}

            {nav === "overview" && (
              <>
                <header className="flex items-end justify-between">
                  <div>
                    <h1 className="text-[22px] font-semibold tracking-tight text-white">Overview</h1>
                    <p className="mt-0.5 text-[13px] text-zinc-400">Your desktop. Your rules.</p>
                  </div>
                  <div className="flex items-center gap-2">
                    <button
                      onClick={() => setNav("customize")}
                      className="rounded-lg border border-white/[0.1] bg-white/[0.04] px-3 py-1.5 text-[12px] font-medium text-zinc-200 transition hover:bg-white/[0.08]"
                    >
                      Customize
                    </button>
                    <button
                      onClick={() => void addWidgetKind("clock", "Desktop Clock")}
                      className="inline-flex items-center gap-1.5 rounded-lg bg-sky-400 px-3 py-1.5 text-[12px] font-semibold text-zinc-950 transition hover:bg-sky-300"
                    >
                      <Plus className="h-3.5 w-3.5" /> Add Clock
                    </button>
                  </div>
                </header>

                <ClockPreview widget={selectedWidget} metrics={metrics} />

                {metrics && (
                  <div className="panel-card px-4 py-3.5">
                    <div className="mb-2.5 flex items-center justify-between">
                      <span className="text-[11px] font-medium text-zinc-400">System</span>
                      <button
                        onClick={() => void refreshMetrics()}
                        className="inline-flex items-center gap-1 text-[11px] text-zinc-500 transition hover:text-zinc-200"
                      >
                        <RefreshCw className="h-3 w-3" /> Refresh
                      </button>
                    </div>
                    <div className="grid grid-cols-5 divide-x divide-white/[0.06] text-left">
                      <Stat label={`CPU · ${metrics.cpuCores}c`} value={`${metrics.cpuPercent.toFixed(1)}%`} />
                      <Stat label="Memory" value={`${metrics.ramPercent.toFixed(0)}%`} />
                      <Stat label="APFS Free" value={`${(metrics.storageFreeBytes / 1_073_741_824).toFixed(0)} GB`} />
                      <Stat label="Battery" value={metrics.batteryPresent && metrics.batteryPercent !== null ? `${metrics.batteryPercent}%` : "AC"} />
                      <Stat label="Network" value={formatNetRate(metrics.networkRxBytesPerSec)} />
                    </div>
                  </div>
                )}

                <section className="space-y-2">
                  <div className="flex items-center justify-between">
                    <h2 className="text-[12px] font-medium text-zinc-400">Active Widgets</h2>
                    <button onClick={() => setNav("widgets")} className="text-[11px] text-sky-400 hover:text-sky-300">
                      Manage all
                    </button>
                  </div>
                  <div className="panel-card divide-y divide-white/[0.06]">
                    {config.widgets.map((w) => (
                      <div
                        key={w.id}
                        onClick={() => {
                          setSelectedId(w.id);
                          setNav("customize");
                        }}
                        className="flex cursor-pointer items-center justify-between px-4 py-3 transition hover:bg-white/[0.025]"
                      >
                        <div>
                          <div className="text-[13px] font-medium text-zinc-100">{w.name}</div>
                          <div className="text-[11px] text-zinc-500">
                            {w.kind} · {w.appearance.fontFamily}
                            {w.appearance.animation && w.appearance.animation !== "none" ? ` · ${w.appearance.animation.replace("_", " ")}` : ""}
                          </div>
                        </div>
                        <span className={`text-[11px] ${w.enabled ? "text-emerald-400" : "text-zinc-500"}`}>
                          {w.enabled ? "Visible" : "Hidden"}
                        </span>
                      </div>
                    ))}
                  </div>
                </section>
              </>
            )}

            {nav === "widgets" && (
              <div className="space-y-7">
                <header className="flex items-end justify-between">
                  <div>
                    <h1 className="text-[22px] font-semibold tracking-tight text-white">Widgets</h1>
                    <p className="mt-0.5 text-[13px] text-zinc-400">Rename, toggle, customize, or add desktop widgets.</p>
                  </div>
                </header>

                <div className="panel-card divide-y divide-white/[0.06]">
                  {config.widgets.map((w) => (
                    <div
                      key={w.id}
                      onClick={() => setSelectedId(w.id)}
                      className={`flex cursor-pointer items-center justify-between px-4 py-3.5 transition ${
                        selectedId === w.id ? "bg-white/[0.03]" : "hover:bg-white/[0.02]"
                      }`}
                    >
                      <div className="min-w-0 flex-1 pr-4">
                        <div className="flex items-center gap-2">
                          {renamingId === w.id ? (
                            <div className="flex items-center gap-1.5" onClick={(e) => e.stopPropagation()}>
                              <input
                                autoFocus
                                value={renameDraft}
                                onChange={(e) => setRenameDraft(e.target.value)}
                                onKeyDown={(e) => {
                                  if (e.key === "Enter") void commitRename(w, renameDraft);
                                  if (e.key === "Escape") setRenamingId(null);
                                }}
                                className="studio-input w-48 font-medium"
                              />
                              <button
                                onClick={() => void commitRename(w, renameDraft)}
                                className="rounded bg-sky-400 p-1 text-zinc-950 hover:bg-sky-300"
                              >
                                <Check className="h-3 w-3" />
                              </button>
                              <button
                                onClick={() => setRenamingId(null)}
                                className="rounded border border-white/10 p-1 text-zinc-400 hover:text-white"
                              >
                                <X className="h-3 w-3" />
                              </button>
                            </div>
                          ) : (
                            <>
                              <span className="truncate text-[13px] font-medium text-white">{w.name}</span>
                              <button
                                onClick={(e) => {
                                  e.stopPropagation();
                                  setRenamingId(w.id);
                                  setRenameDraft(w.name);
                                }}
                                title="Rename"
                                className="rounded p-1 text-zinc-500 transition hover:bg-white/[0.08] hover:text-zinc-200"
                              >
                                <Pencil className="h-3 w-3" />
                              </button>
                            </>
                          )}
                          <span className="rounded bg-white/[0.06] px-1.5 py-0.5 text-[10px] uppercase text-zinc-400">
                            {w.kind}
                          </span>
                        </div>
                        <div className="mt-0.5 text-[11px] text-zinc-500">
                          {w.appearance.fontFamily} · ({Math.round(w.position.x)}, {Math.round(w.position.y)}) · {Math.round(w.position.width)}×{Math.round(w.position.height)}
                        </div>
                      </div>

                      <div className="flex items-center gap-1.5" onClick={(e) => e.stopPropagation()}>
                        <button
                          onClick={() => {
                            setSelectedId(w.id);
                            setNav("customize");
                          }}
                          className="rounded-md border border-white/[0.08] px-2.5 py-1 text-[11px] text-zinc-200 transition hover:bg-white/[0.08]"
                        >
                          Edit
                        </button>
                        <button
                          onClick={() =>
                            void commitWidget({
                              ...w,
                              interaction: { ...w.interaction, clickThrough: !w.interaction.clickThrough },
                            })
                          }
                          title="Click-through"
                          className={`rounded-md border p-1.5 transition ${
                            w.interaction.clickThrough
                              ? "border-sky-400/40 bg-sky-400/15 text-sky-300"
                              : "border-white/[0.08] text-zinc-400 hover:text-white"
                          }`}
                        >
                          <MousePointerClick className="h-3.5 w-3.5" />
                        </button>
                        <button
                          onClick={() => void commitWidget({ ...w, enabled: !w.enabled })}
                          title="Visibility"
                          className="rounded-md border border-white/[0.08] p-1.5 text-zinc-300 transition hover:text-white"
                        >
                          {w.enabled ? <Eye className="h-3.5 w-3.5" /> : <EyeOff className="h-3.5 w-3.5 opacity-45" />}
                        </button>
                        <button
                          disabled={config.widgets.length <= 1}
                          onClick={() => void removeWidget(w.id)}
                          title="Remove"
                          className="rounded-md border border-white/[0.08] p-1.5 text-zinc-400 transition hover:border-red-400/40 hover:text-red-300 disabled:opacity-30"
                        >
                          <Trash2 className="h-3.5 w-3.5" />
                        </button>
                      </div>
                    </div>
                  ))}
                </div>

                <section className="space-y-3">
                  <h2 className="text-[12px] font-medium text-zinc-400">Add to Desktop</h2>
                  <div className="grid grid-cols-2 gap-2.5 sm:grid-cols-3">
                    {catalog.map((item) => (
                      <button
                        key={item.kind}
                        onClick={() => void addWidgetKind(item.kind, item.displayName)}
                        className="panel-card flex flex-col items-start p-3.5 text-left transition hover:border-white/[0.16] hover:bg-[#191d24]"
                      >
                        <div className="flex w-full items-center justify-between">
                          <span className="text-[13px] font-medium text-zinc-100">{item.displayName}</span>
                          <Plus className="h-3.5 w-3.5 text-zinc-500" />
                        </div>
                        <p className="mt-1 line-clamp-2 text-[11px] leading-relaxed text-zinc-500">{item.description}</p>
                      </button>
                    ))}
                  </div>
                </section>
              </div>
            )}

            {nav === "skins" && (
              <div className="space-y-7">
                <header>
                  <h1 className="text-[22px] font-semibold tracking-tight text-white">Skins</h1>
                  <p className="mt-0.5 text-[13px] text-zinc-400">
                    10 handcrafted clock skins with matching day, date, time, and curated fonts.
                  </p>
                </header>

                <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
                  {FAMOUS_SKINS.map((skin) => {
                    const isActive =
                      selectedWidget.kind === "clock" &&
                      (selectedWidget.clock?.skinStyle ?? "standard") === skin.skinStyle;
                    const previewWidget: WidgetInstance = {
                      ...selectedWidget,
                      kind: "clock",
                      appearance: skin.appearance,
                      clock: {
                        ...(selectedWidget.clock ?? DEFAULT_CONFIG.widgets[0].clock!),
                        mode: "digital",
                        skinStyle: skin.skinStyle,
                        use24Hour: skin.use24Hour,
                        showDay: true,
                        showDate: true,
                        dateFormat: skin.dateFormat,
                      },
                    };
                    return (
                      <div
                        key={skin.id}
                        className={`panel-card flex flex-col justify-between p-3.5 ${
                          isActive ? "ring-1 ring-sky-400/50" : ""
                        }`}
                      >
                        <div>
                          <ClockPreview widget={previewWidget} compact />
                          <div className="mt-3 flex items-center justify-between px-0.5">
                            <div>
                              <h3 className="text-[13px] font-semibold text-white">{skin.name}</h3>
                              <span className="text-[11px] text-zinc-500">
                                {skin.inspiration} · {skin.appearance.fontFamily}
                              </span>
                            </div>
                            <button
                              onClick={() => void applySkin(skin)}
                              className={`rounded-md px-3 py-1 text-[11px] font-medium transition ${
                                isActive
                                  ? "bg-sky-400/15 text-sky-300"
                                  : "bg-white/[0.06] text-zinc-100 hover:bg-sky-400 hover:text-zinc-950"
                              }`}
                            >
                              {isActive ? "Applied" : "Apply"}
                            </button>
                          </div>
                        </div>
                      </div>
                    );
                  })}
                </div>

                <section className="space-y-3">
                  <h2 className="text-[12px] font-medium text-zinc-400">Global Surface Themes</h2>
                  <div className="grid grid-cols-2 gap-3 md:grid-cols-4">
                    {BUILT_IN_THEMES.map((theme) => (
                      <button
                        key={theme.id}
                        onClick={() => void applyTheme(theme.id)}
                        className={`panel-card flex flex-col items-start gap-2.5 p-3.5 text-left transition hover:border-white/[0.18] ${
                          config.activeThemeId === theme.id ? "ring-1 ring-sky-400/50" : ""
                        }`}
                      >
                        <div className="flex gap-1.5">
                          {[theme.appearance.textColor, theme.appearance.accentColor, theme.appearance.backgroundColor].map((hex) => (
                            <span key={hex} className="h-3.5 w-3.5 rounded-full border border-white/15" style={{ backgroundColor: hex }} />
                          ))}
                        </div>
                        <span className="text-[12px] font-medium text-zinc-100">{theme.name}</span>
                      </button>
                    ))}
                  </div>
                </section>
              </div>
            )}

            {nav === "settings" && (
              <div className="space-y-6">
                <header>
                  <h1 className="text-[22px] font-semibold tracking-tight text-white">Settings</h1>
                  <p className="mt-0.5 text-[13px] text-zinc-400">Configuration, runtime status, and developer information.</p>
                </header>

                <div className="panel-card divide-y divide-white/[0.06] text-[12px]">
                  <div className="flex items-center justify-between px-4 py-3">
                    <span className="text-zinc-400">Config Path</span>
                    <code className="max-w-[380px] truncate rounded bg-white/[0.05] px-2 py-0.5 font-mono text-[11px] text-zinc-300">
                      {configPath}
                    </code>
                  </div>
                  <div className="flex items-center justify-between px-4 py-3">
                    <span className="text-zinc-400">Schema Version</span>
                    <span className="font-mono text-zinc-200">v{config.schemaVersion}</span>
                  </div>
                  <div className="flex items-center justify-between px-4 py-3">
                    <span className="text-zinc-400">Sync Configuration</span>
                    <button
                      onClick={() =>
                        void chronixApi.reloadConfig().then((c) => {
                          if (c) {
                            setConfig(c);
                            notify("Config reloaded");
                          }
                        })
                      }
                      className="inline-flex items-center gap-1.5 rounded-md border border-white/[0.1] bg-white/[0.04] px-2.5 py-1 text-[11px] text-zinc-200 transition hover:bg-white/[0.08]"
                    >
                      <RefreshCw className="h-3 w-3" /> Reload
                    </button>
                  </div>
                </div>

                {/* Developer Info */}
                <section className="panel-card overflow-hidden">
                  <div className="hairline-b flex items-center gap-2 px-4 py-3">
                    <Code2 className="h-4 w-4 text-sky-400" />
                    <h2 className="text-[13px] font-medium text-white">About &amp; Developer Info</h2>
                  </div>
                  <div className="divide-y divide-white/[0.06] text-[12px]">
                    <div className="flex items-center justify-between px-4 py-3">
                      <span className="text-zinc-400">Application</span>
                      <span className="font-medium text-zinc-100">Chronix Studio v0.1.0</span>
                    </div>
                    <div className="flex items-center justify-between px-4 py-3">
                      <span className="text-zinc-400">Developer</span>
                      <span className="font-medium text-white">Jaiki-839</span>
                    </div>
                    <div className="flex items-center justify-between px-4 py-3">
                      <span className="text-zinc-400">Contributors</span>
                      <span className="text-zinc-200">Chronix Contributors (Open Source)</span>
                    </div>
                    <div className="flex items-center justify-between px-4 py-3">
                      <span className="text-zinc-400">License</span>
                      <span className="rounded bg-white/[0.06] px-2 py-0.5 font-mono text-[11px] text-zinc-200">MIT</span>
                    </div>
                    <div className="flex items-center justify-between px-4 py-3">
                      <span className="text-zinc-400">Target Platform</span>
                      <span className="text-zinc-200">macOS 14+ · Apple Silicon (arm64)</span>
                    </div>
                    <div className="flex items-center justify-between px-4 py-3">
                      <span className="text-zinc-400">Architecture</span>
                      <span className="text-zinc-300">Swift / AppKit · Rust · Tauri v2 · React 19</span>
                    </div>
                    <div className="px-4 py-3 text-[11px] leading-relaxed text-zinc-500">
                      Declarative <code className="font-mono text-zinc-300">.chronix</code> widget ecosystem with explicit capability permissions and GPU-composited desktop rendering.
                    </div>
                  </div>
                </section>
              </div>
            )}
          </div>
        </main>
      )}

      {statusNote && (
        <div className="fixed right-5 bottom-5 z-50 rounded-lg border border-white/10 bg-[#181c23]/95 px-3.5 py-2 text-[12px] text-zinc-100 shadow-lg backdrop-blur">
          {statusNote}
        </div>
      )}
    </div>
  );
}

function Stat({ label, value }: { label: string; value: string }) {
  return (
    <div className="px-3 first:pl-0 last:pr-0">
      <div className="text-[10px] text-zinc-500">{label}</div>
      <div className="mt-0.5 text-[15px] font-semibold tabular-nums text-zinc-100">{value}</div>
    </div>
  );
}
