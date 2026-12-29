import { useEffect, useState } from "react";
import {
  BatteryCharging,
  ExternalLink,
  Film,
  Gauge,
  Image as ImageIcon,
  Leaf,
  Lock,
  Maximize2,
  Monitor,
  Pause,
  Play,
  Plus,
  Search,
  SkipForward,
  Sparkles,
  Trash2,
  Volume2,
  VolumeX,
} from "lucide-react";
import { chronixApi, DEFAULT_WALLPAPER_SETTINGS, isTauriRuntime } from "../api";
import {
  WallpaperAutoChange,
  WallpaperEffect,
  WallpaperFitMode,
  WallpaperItem,
  WallpaperSettings,
} from "../types";
import { SegmentedControl, SliderRow, Switch } from "./Controls";

type SubTab = "library" | "effects" | "settings";
type MediaFilter = "all" | "video" | "image";

const EFFECT_PRESETS: { id: WallpaperEffect; name: string; desc: string }[] = [
  { id: "none", name: "None", desc: "Pure video or photo" },
  { id: "snow", name: "Let It Snow", desc: "Soft drifting snowfall" },
  { id: "rain", name: "Midnight Rain", desc: "Sleek diagonal rain" },
  { id: "sakura", name: "Sakura Petals", desc: "Floating pink blossoms" },
  { id: "fireflies", name: "Fireflies", desc: "Warm golden bokeh" },
  { id: "stars", name: "Starfield", desc: "Subtle twinkling stars" },
  { id: "aurora", name: "Aurora Veil", desc: "Northern lights glow" },
];

function formatSize(bytes: number): string {
  if (bytes >= 1_073_741_824) return `${(bytes / 1_073_741_824).toFixed(1)} GB`;
  return `${(bytes / 1_048_576).toFixed(1)} MB`;
}

function formatDuration(sec: number): string {
  if (!sec || sec <= 0) return "Still";
  const m = Math.floor(sec / 60);
  const s = Math.floor(sec % 60);
  return `${m}:${String(s).padStart(2, "0")}`;
}

export function WallpapersView({
  wallpaper,
  saverInstalled,
  onUpdate,
  onImport,
  onRemove,
  onInstallSaver,
  onMatchWidgetColors,
  onNotify,
}: {
  wallpaper?: WallpaperSettings;
  saverInstalled: boolean;
  onUpdate: (next: WallpaperSettings) => void;
  onImport: () => void;
  onRemove: (id: string) => void;
  onInstallSaver: () => void;
  onMatchWidgetColors: () => void;
  onNotify: (msg: string) => void;
}) {
  const wp: WallpaperSettings = { ...DEFAULT_WALLPAPER_SETTINGS, ...(wallpaper ?? {}) };
  const [subTab, setSubTab] = useState<SubTab>("library");
  const [filter, setFilter] = useState<MediaFilter>("all");
  const [query, setQuery] = useState("");
  const [thumbs, setThumbs] = useState<Record<string, string>>({});

  useEffect(() => {
    if (!isTauriRuntime()) return;
    for (const item of wp.items) {
      if (item.thumbnailPath && !thumbs[item.id]) {
        void chronixApi
          .readThumbnailDataUrl(item.thumbnailPath)
          .then((url) => {
            if (url) {
              setThumbs((prev) => ({ ...prev, [item.id]: url }));
            }
          })
          .catch(() => {});
      }
    }
  }, [wp.items, thumbs]);

  const activeItem: WallpaperItem | undefined =
    wp.items.find((i) => i.id === wp.activeId) ?? wp.items[0];

  const filteredItems = wp.items.filter((item) => {
    if (filter !== "all" && item.mediaType !== filter) return false;
    if (query.trim() && !item.title.toLowerCase().includes(query.trim().toLowerCase())) return false;
    return true;
  });

  const patch = (partial: Partial<WallpaperSettings>) => onUpdate({ ...wp, ...partial });

  const selectNext = () => {
    if (wp.items.length <= 1) return;
    const idx = wp.items.findIndex((i) => i.id === activeItem?.id);
    const next = wp.items[(idx + 1) % wp.items.length];
    patch({ activeId: next.id, enabled: true, paused: false });
    onNotify(`Playing ${next.title}`);
  };

  const syncLockScreen = async () => {
    if (!activeItem) {
      onNotify("Add a wallpaper first");
      return;
    }
    const ok = await chronixApi.syncLockScreenStill(activeItem.filePath);
    onNotify(ok ? "Synced still frame for Lock Screen" : "Could not sync Lock Screen still");
  };

  return (
    <div className="space-y-6">
      {/* Header + Sub-tabs matching reference */}
      <header className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-[22px] font-semibold tracking-tight text-white">Wallpapers</h1>
          <p className="mt-0.5 text-[13px] text-zinc-400">
            4K MP4 / MOV live wallpapers, ambient effects, and energy-smart playback.
          </p>
        </div>
        <div className="w-[260px]">
          <SegmentedControl<SubTab>
            value={subTab}
            onChange={setSubTab}
            options={[
              { value: "library", label: "Library" },
              { value: "effects", label: "Effects" },
              { value: "settings", label: "Settings" },
            ]}
          />
        </div>
      </header>

      {/* Hero Banner */}
      <div className="relative overflow-hidden rounded-2xl border border-white/[0.08] bg-[#12161d]">
        {activeItem && thumbs[activeItem.id] ? (
          <img
            src={thumbs[activeItem.id]}
            alt={activeItem.title}
            className="h-[220px] w-full object-cover opacity-55"
          />
        ) : (
          <div className="h-[220px] w-full bg-[radial-gradient(ellipse_at_top_right,_rgba(56,189,248,0.22),_rgba(15,23,42,0.95)_58%,_#090b10_100%)]" />
        )}
        <div className="absolute inset-0 bg-gradient-to-t from-[#0b0c0e] via-[#0b0c0e]/45 to-transparent" />
        <div className="absolute inset-x-0 bottom-0 flex flex-wrap items-end justify-between gap-4 p-6">
          <div>
            <div className="inline-flex items-center gap-1.5 text-[10px] font-semibold tracking-[0.18em] text-emerald-300 uppercase">
              <span className={`h-1.5 w-1.5 rounded-full ${wp.enabled && !wp.paused ? "bg-emerald-400" : "bg-zinc-500"}`} />
              {wp.enabled ? (wp.paused ? "Paused" : "On your desktop") : activeItem ? "Ready to play" : "No wallpaper added"}
            </div>
            <h2 className="mt-1.5 text-[24px] font-semibold tracking-tight text-white">
              {activeItem ? activeItem.title : "Upload your first 4K live wallpaper"}
            </h2>
            <p className="mt-0.5 text-[12px] text-zinc-300/80 tabular-nums">
              {activeItem
                ? `${activeItem.width > 0 ? `${activeItem.width}×${activeItem.height}` : activeItem.mediaType.toUpperCase()} · ${formatSize(activeItem.fileSizeBytes)} · ${formatDuration(activeItem.durationSeconds)}`
                : "Supports 4K MP4, MOV, M4V, HEIC, PNG, JPG, and WEBP"}
            </p>
            <div className="mt-4 flex flex-wrap items-center gap-2">
              {activeItem ? (
                <>
                  <button
                    onClick={() => patch({ enabled: true, paused: wp.enabled ? !wp.paused : false })}
                    className="inline-flex items-center gap-1.5 rounded-lg bg-white/[0.14] px-3.5 py-1.5 text-[12px] font-medium text-white backdrop-blur transition hover:bg-white/[0.22]"
                  >
                    {wp.enabled && !wp.paused ? <Pause className="h-3.5 w-3.5" /> : <Play className="h-3.5 w-3.5" />}
                    {wp.enabled && !wp.paused ? "Pause" : "Play"}
                  </button>
                  <button
                    onClick={selectNext}
                    disabled={wp.items.length <= 1}
                    className="inline-flex items-center gap-1.5 rounded-lg bg-white/[0.08] px-3 py-1.5 text-[12px] font-medium text-zinc-100 backdrop-blur transition hover:bg-white/[0.16] disabled:opacity-40"
                  >
                    <SkipForward className="h-3.5 w-3.5" /> Next
                  </button>
                  <button
                    onClick={onMatchWidgetColors}
                    className="inline-flex items-center gap-1.5 rounded-lg bg-white/[0.08] px-3 py-1.5 text-[12px] font-medium text-zinc-100 backdrop-blur transition hover:bg-white/[0.16]"
                  >
                    <Sparkles className="h-3.5 w-3.5 text-sky-300" /> Match Widgets
                  </button>
                </>
              ) : (
                <button
                  onClick={onImport}
                  className="inline-flex items-center gap-1.5 rounded-lg bg-sky-400 px-3.5 py-1.5 text-[12px] font-semibold text-zinc-950 transition hover:bg-sky-300"
                >
                  <Plus className="h-3.5 w-3.5" /> Add Wallpaper
                </button>
              )}
            </div>
          </div>
          {activeItem && (
            <button
              onClick={() => patch({ enabled: !wp.enabled })}
              className="rounded-lg border border-white/15 bg-black/40 px-3 py-1.5 text-[11px] font-medium text-zinc-200 backdrop-blur transition hover:bg-black/60"
            >
              {wp.enabled ? "Turn Off" : "Turn On"}
            </button>
          )}
        </div>
      </div>

      {/* Sub-tab: Library */}
      {subTab === "library" && (
        <div className="space-y-4">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="flex items-center gap-2.5">
              <span className="text-[12px] text-zinc-400">Auto-change</span>
              <div className="w-[220px]">
                <SegmentedControl<WallpaperAutoChange>
                  value={wp.autoChange}
                  onChange={(autoChange) => patch({ autoChange })}
                  options={[
                    { value: "off", label: "Off" },
                    { value: "shuffle", label: "Shuffle" },
                    { value: "day_night", label: "Day & Night" },
                  ]}
                />
              </div>
            </div>
            <div className="flex items-center gap-2">
              <div className="w-[170px]">
                <SegmentedControl<MediaFilter>
                  value={filter}
                  onChange={setFilter}
                  options={[
                    { value: "all", label: "All" },
                    { value: "video", label: "Live" },
                    { value: "image", label: "Pictures" },
                  ]}
                />
              </div>
              <div className="relative">
                <Search className="pointer-events-none absolute top-1/2 left-2.5 h-3.5 w-3.5 -translate-y-1/2 text-zinc-500" />
                <input
                  value={query}
                  onChange={(e) => setQuery(e.target.value)}
                  placeholder="Search library"
                  className="studio-input w-44 pl-8"
                />
              </div>
            </div>
          </div>

          <div className="grid grid-cols-1 gap-3.5 sm:grid-cols-2 lg:grid-cols-3">
            {/* Dashed Add Wallpaper tile */}
            <button
              onClick={onImport}
              className="flex aspect-video flex-col items-center justify-center gap-2 rounded-xl border border-dashed border-white/15 bg-white/[0.02] text-zinc-400 transition hover:border-sky-400/50 hover:bg-sky-400/[0.05] hover:text-zinc-100"
            >
              <Plus className="h-5 w-5" />
              <span className="text-[12px] font-medium">Add Wallpaper</span>
              <span className="text-[10px] text-zinc-500">4K MP4 · MOV · HEIC · PNG</span>
            </button>

            {filteredItems.map((item) => {
              const isOnScreen = wp.enabled && wp.activeId === item.id;
              return (
                <div
                  key={item.id}
                  onClick={() => {
                    patch({ activeId: item.id, enabled: true, paused: false });
                    onNotify(`Set "${item.title}" on desktop`);
                  }}
                  className={`group relative aspect-video cursor-pointer overflow-hidden rounded-xl border bg-[#12161d] transition ${
                    isOnScreen
                      ? "border-emerald-400/70 ring-1 ring-emerald-400/35"
                      : "border-white/[0.08] hover:border-white/25"
                  }`}
                >
                  {thumbs[item.id] ? (
                    <img
                      src={thumbs[item.id]}
                      alt={item.title}
                      className="h-full w-full object-cover transition duration-300 group-hover:scale-[1.03]"
                    />
                  ) : (
                    <div className="flex h-full w-full items-center justify-center bg-zinc-900 text-zinc-500">
                      {item.mediaType === "video" ? <Film className="h-7 w-7" /> : <ImageIcon className="h-7 w-7" />}
                    </div>
                  )}

                  {isOnScreen && (
                    <span className="absolute top-2.5 left-2.5 inline-flex items-center gap-1 rounded-full bg-black/65 px-2 py-0.5 text-[10px] font-semibold tracking-wide text-emerald-300 uppercase backdrop-blur">
                      <span className="h-1.5 w-1.5 rounded-full bg-emerald-400" /> On Screen
                    </span>
                  )}

                  <span className="absolute top-2.5 right-2.5 rounded-md bg-black/60 p-1 text-zinc-200 backdrop-blur">
                    {item.mediaType === "video" ? <Film className="h-3 w-3" /> : <ImageIcon className="h-3 w-3" />}
                  </span>

                  <div className="absolute inset-x-0 bottom-0 flex items-end justify-between bg-gradient-to-t from-black/80 via-black/35 to-transparent p-2.5">
                    <div className="min-w-0">
                      <div className="truncate text-[12px] font-medium text-white">{item.title}</div>
                      <div className="text-[10px] text-zinc-300/80 tabular-nums">
                        {item.width > 0 ? `${item.width}×${item.height}` : item.mediaType.toUpperCase()} · {formatSize(item.fileSizeBytes)}
                      </div>
                    </div>
                    <button
                      onClick={(e) => {
                        e.stopPropagation();
                        onRemove(item.id);
                      }}
                      title="Remove wallpaper"
                      className="rounded-md bg-black/60 p-1.5 text-zinc-300 opacity-0 transition group-hover:opacity-100 hover:text-red-300"
                    >
                      <Trash2 className="h-3.5 w-3.5" />
                    </button>
                  </div>
                </div>
              );
            })}
          </div>
        </div>
      )}

      {/* Sub-tab: Effects */}
      {subTab === "effects" && (
        <div className="space-y-5">
          <div className="panel-card space-y-4 p-5">
            <div className="flex items-center justify-between">
              <div>
                <h3 className="text-[13px] font-semibold text-white">Ambient Effects</h3>
                <p className="text-[12px] text-zinc-400">GPU-accelerated particle overlays rendered over your wallpaper.</p>
              </div>
              <span className="rounded bg-white/[0.06] px-2 py-0.5 text-[10px] text-zinc-400">Core Animation</span>
            </div>
            <div className="grid grid-cols-2 gap-2.5 sm:grid-cols-3 lg:grid-cols-4">
              {EFFECT_PRESETS.map((eff) => {
                const active = wp.effect === eff.id;
                return (
                  <button
                    key={eff.id}
                    onClick={() => {
                      patch({ effect: eff.id });
                      onNotify(`Effect: ${eff.name}`);
                    }}
                    className={`flex flex-col items-start rounded-xl border px-3.5 py-3 text-left transition ${
                      active
                        ? "border-sky-400/70 bg-sky-400/12 text-white"
                        : "border-white/[0.07] bg-white/[0.02] text-zinc-300 hover:bg-white/[0.06]"
                    }`}
                  >
                    <span className="text-[13px] font-medium">{eff.name}</span>
                    <span className="mt-0.5 text-[11px] text-zinc-500">{eff.desc}</span>
                  </button>
                );
              })}
            </div>
            <SliderRow
              label="Effect Intensity"
              value={wp.effectIntensity}
              display={`${Math.round(wp.effectIntensity * 100)}%`}
              min={0.15}
              max={1.0}
              step={0.05}
              onChange={(effectIntensity) => patch({ effectIntensity })}
            />
          </div>

          <div className="panel-card p-5">
            <Switch
              label="3D Mouse Parallax Depth (subtle floating camera shift)"
              checked={wp.parallax3d}
              onChange={(parallax3d) => patch({ parallax3d })}
            />
          </div>
        </div>
      )}

      {/* Sub-tab: Settings (Matches Wallsflow Reference) */}
      {subTab === "settings" && (
        <div className="space-y-6">
          <section className="space-y-2">
            <h3 className="px-1 text-[11px] font-medium tracking-wider text-zinc-500 uppercase">Playback</h3>
            <div className="panel-card divide-y divide-white/[0.06]">
              <SettingRow
                icon={wp.muted ? VolumeX : Volume2}
                title="Sound"
                subtitle="Play wallpaper audio out loud"
              >
                <Switch checked={!wp.muted} onChange={(on) => patch({ muted: !on })} />
              </SettingRow>
              <SettingRow
                icon={Gauge}
                title="Playback Speed"
                subtitle="Slow down or speed up the motion"
              >
                <select
                  value={String(wp.playbackSpeed)}
                  onChange={(e) => patch({ playbackSpeed: Number(e.target.value) })}
                  className="studio-select"
                >
                  <option value="0.5">0.5×</option>
                  <option value="1">1×</option>
                  <option value="1.5">1.5×</option>
                  <option value="2">2×</option>
                </select>
              </SettingRow>
              <SettingRow
                icon={Maximize2}
                title="Fit to screen"
                subtitle="Fills the screen — edges may be cropped"
              >
                <select
                  value={wp.fitMode}
                  onChange={(e) => patch({ fitMode: e.target.value as WallpaperFitMode })}
                  className="studio-select"
                >
                  <option value="fill">Fill</option>
                  <option value="fit">Fit</option>
                  <option value="stretch">Stretch</option>
                </select>
              </SettingRow>
            </div>
          </section>

          <section className="space-y-2">
            <h3 className="px-1 text-[11px] font-medium tracking-wider text-zinc-500 uppercase">Import</h3>
            <div className="panel-card">
              <SettingRow
                icon={Sparkles}
                title="Quality"
                subtitle="Keep the original 4K MP4/MOV file — best quality"
              >
                <span className="rounded-md border border-white/[0.1] bg-white/[0.04] px-3 py-1 text-[12px] text-zinc-200">
                  Original
                </span>
              </SettingRow>
            </div>
          </section>

          <section className="space-y-2">
            <h3 className="px-1 text-[11px] font-medium tracking-wider text-zinc-500 uppercase">Energy</h3>
            <div className="panel-card divide-y divide-white/[0.06]">
              <SettingRow
                icon={Monitor}
                title="Pause when covered"
                subtitle="Stop playback when a fullscreen window hides the desktop"
              >
                <Switch checked={wp.pauseWhenCovered} onChange={(pauseWhenCovered) => patch({ pauseWhenCovered })} />
              </SettingRow>
              <SettingRow
                icon={BatteryCharging}
                title="Pause on low battery"
                subtitle="Stop playback below 20% to save power"
              >
                <Switch checked={wp.pauseOnLowBattery} onChange={(pauseOnLowBattery) => patch({ pauseOnLowBattery })} />
              </SettingRow>
              <SettingRow
                icon={Leaf}
                title="Pause in Low Power Mode"
                subtitle="Stop playback while macOS Low Power Mode is on"
              >
                <Switch checked={wp.pauseInLowPowerMode} onChange={(pauseInLowPowerMode) => patch({ pauseInLowPowerMode })} />
              </SettingRow>
            </div>
          </section>

          <section className="space-y-2">
            <h3 className="px-1 text-[11px] font-medium tracking-wider text-zinc-500 uppercase">Lock Screen</h3>
            <div className="panel-card divide-y divide-white/[0.06]">
              <SettingRow
                icon={Lock}
                title="Chronix Live Screen Saver (Animated Video)"
                subtitle={saverInstalled ? "Installed in ~/Library/Screen Savers — pick 'Chronix Live' in System Settings" : "Installs a native ScreenSaverView playing your active 4K Chronix video when idle/locked"}
              >
                <button
                  onClick={onInstallSaver}
                  className="inline-flex items-center gap-1.5 rounded-lg bg-sky-400 px-3 py-1.5 text-[11px] font-semibold text-zinc-950 transition hover:bg-sky-300"
                >
                  {saverInstalled ? "Reinstall & Open" : "Install Live Saver"}
                </button>
              </SettingRow>
              <SettingRow
                icon={Lock}
                title="Sync Lock Screen Still Frame"
                subtitle="Automatically extracts a crisp frame behind the macOS password prompt"
              >
                <Switch checked={wp.syncLockScreenStill} onChange={(syncLockScreenStill) => patch({ syncLockScreenStill })} />
              </SettingRow>
              <div className="flex flex-wrap items-center justify-between gap-3 px-4 py-3.5 text-[12px]">
                <p className="max-w-md text-[11px] leading-relaxed text-zinc-400">
                  macOS blocks third-party windows over the password prompt itself. Install <strong className="text-zinc-200">Chronix Live</strong> for real 4K animated video during Screen Saver / lock idle, plus keep the still frame synced behind the password box.
                </p>
                <div className="flex items-center gap-2">
                  <button
                    onClick={() => void syncLockScreen()}
                    className="rounded-lg border border-white/[0.1] bg-white/[0.04] px-3 py-1.5 text-[11px] font-medium text-zinc-200 transition hover:bg-white/[0.1]"
                  >
                    Sync Still Now
                  </button>
                  <button
                    onClick={() => void chronixApi.openLockScreenSettings()}
                    className="inline-flex items-center gap-1 rounded-lg border border-white/[0.1] bg-white/[0.04] px-3 py-1.5 text-[11px] font-medium text-zinc-200 transition hover:bg-white/[0.1]"
                  >
                    <ExternalLink className="h-3 w-3" /> Wallpaper Settings
                  </button>
                </div>
              </div>
            </div>
          </section>
        </div>
      )}
    </div>
  );
}

function SettingRow({
  icon: Icon,
  title,
  subtitle,
  children,
}: {
  icon: typeof Monitor;
  title: string;
  subtitle: string;
  children: React.ReactNode;
}) {
  return (
    <div className="flex items-center justify-between gap-4 px-4 py-3.5">
      <div className="flex items-center gap-3">
        <Icon className="h-4 w-4 shrink-0 text-emerald-300/85" />
        <div>
          <div className="text-[13px] font-medium text-zinc-100">{title}</div>
          <div className="text-[11px] text-zinc-500">{subtitle}</div>
        </div>
      </div>
      <div className="shrink-0">{children}</div>
    </div>
  );
}
