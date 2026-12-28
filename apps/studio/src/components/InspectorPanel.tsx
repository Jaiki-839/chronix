import { useState } from "react";
import { Sparkles, Trash2 } from "lucide-react";
import { COLOR_PALETTES, CURATED_FONTS } from "../presets";
import {
  BlurMaterialToken,
  ClockMode,
  ClockSkinStyle,
  FontWeightToken,
  SpacesMode,
  TextHorizontalAlignment,
  TypographyStylePreset,
  WallpaperPalette,
  WidgetAnimationPreset,
  WidgetInstance,
  WindowLayerMode,
} from "../types";
import { ColorField, Section, SegmentedControl, SelectRow, SliderRow, Switch } from "./Controls";

type InspectorTab = "style" | "glass" | "motion" | "window";

const TIMEZONES = [
  "system",
  "UTC",
  "America/New_York",
  "America/Los_Angeles",
  "Europe/London",
  "Europe/Berlin",
  "Asia/Kolkata",
  "Asia/Tokyo",
  "Asia/Singapore",
  "Australia/Sydney",
];

const ANIMATION_PRESETS: { id: WidgetAnimationPreset; label: string; meta: string }[] = [
  { id: "none", label: "Static", meta: "Off" },
  { id: "float", label: "Levitate", meta: "Float" },
  { id: "breathe", label: "Breathe", meta: "Pulse" },
  { id: "pulse_glow", label: "Glow", meta: "Neon" },
  { id: "shimmer", label: "Shimmer", meta: "Glass" },
  { id: "tilt_drift", label: "3D Orbit", meta: "Spatial" },
  { id: "spring_fade", label: "Spring", meta: "Pop" },
  { id: "sway", label: "Sway", meta: "Glide" },
];

export function InspectorPanel({
  widget,
  canDelete,
  wallpaperPalette,
  onChange,
  onNotify,
  onMatchWallpaper,
  onDelete,
}: {
  widget: WidgetInstance;
  canDelete: boolean;
  wallpaperPalette: WallpaperPalette | null;
  onChange: (updated: WidgetInstance) => void;
  onNotify?: (message: string) => void;
  onMatchWallpaper: () => void;
  onDelete: () => void;
}) {
  const [tab, setTab] = useState<InspectorTab>("style");
  const app = widget.appearance;

  const setApp = (patch: Partial<WidgetInstance["appearance"]>) =>
    onChange({ ...widget, appearance: { ...app, ...patch } });

  const confirmApply = (label: string, next: WidgetInstance = widget) => {
    onChange(next);
    onNotify?.(`Applied ${label}`);
  };

  return (
    <aside className="hairline-l flex w-[348px] shrink-0 flex-col bg-[#101216]">
      <div className="hairline-b space-y-2.5 px-4 py-3.5">
        <input
          value={widget.name}
          onChange={(e) => onChange({ ...widget, name: e.target.value })}
          placeholder="Widget name"
          className="studio-input w-full text-[13px] font-medium"
        />
        <SegmentedControl<InspectorTab>
          value={tab}
          onChange={setTab}
          options={[
            { value: "style", label: "Style" },
            { value: "glass", label: "Glass" },
            { value: "motion", label: "Motion" },
            { value: "window", label: "Window" },
          ]}
        />
      </div>

      <div className="flex-1 space-y-5 overflow-y-auto px-4 py-4">
        {tab === "style" && (
          <>
            {widget.kind === "clock" && widget.clock && (
              <Section
                title="Clock Format"
                onApply={() => confirmApply("Clock Format")}
                onReset={() => {
                  onChange({
                    ...widget,
                    clock: {
                      ...widget.clock!,
                      mode: "digital",
                      skinStyle: "mond",
                      use24Hour: false,
                      showSeconds: false,
                      showAmPm: true,
                      showDay: true,
                      showDate: true,
                      showTimezone: false,
                      dateFormat: "d MMMM, yyyy.",
                      timezone: "system",
                    },
                  });
                  onNotify?.("Reset Clock Format");
                }}
              >
                <SelectRow
                  label="Skin"
                  value={widget.clock.skinStyle ?? "standard"}
                  onChange={(v) =>
                    onChange({
                      ...widget,
                      clock: { ...widget.clock!, mode: "digital", skinStyle: v as ClockSkinStyle },
                    })
                  }
                >
                  <option value="mond">Mond</option>
                  <option value="anurati">Anurati</option>
                  <option value="elegance">Elegance</option>
                  <option value="simple_clean">Simple Clean</option>
                  <option value="neon_horizon">Neon Horizon</option>
                  <option value="horizon_split">Horizon Split</option>
                  <option value="orbit_minimal">Orbit Minimal</option>
                  <option value="chrono_editorial">Chrono Editorial</option>
                  <option value="glass_dock">Glass Dock</option>
                  <option value="standard">Standard</option>
                </SelectRow>

                <SegmentedControl<ClockMode>
                  value={widget.clock.mode}
                  onChange={(mode) => onChange({ ...widget, clock: { ...widget.clock!, mode } })}
                  options={[
                    { value: "digital", label: "Digital" },
                    { value: "analog", label: "Analog" },
                    { value: "hybrid", label: "Hybrid" },
                  ]}
                />

                <SelectRow
                  label="Timezone"
                  value={widget.clock.timezone}
                  onChange={(tz) => onChange({ ...widget, clock: { ...widget.clock!, timezone: tz } })}
                >
                  {TIMEZONES.map((tz) => (
                    <option key={tz} value={tz}>
                      {tz === "system" ? "System Local" : tz}
                    </option>
                  ))}
                </SelectRow>

                <Switch
                  label="24-Hour Time"
                  checked={widget.clock.use24Hour}
                  onChange={(v) => onChange({ ...widget, clock: { ...widget.clock!, use24Hour: v } })}
                />
                <Switch
                  label="Show Seconds"
                  checked={widget.clock.showSeconds}
                  onChange={(v) => onChange({ ...widget, clock: { ...widget.clock!, showSeconds: v } })}
                />
                <Switch
                  label="Show Weekday"
                  checked={widget.clock.showDay}
                  onChange={(v) => onChange({ ...widget, clock: { ...widget.clock!, showDay: v } })}
                />
                <Switch
                  label="Show Date"
                  checked={widget.clock.showDate}
                  onChange={(v) => onChange({ ...widget, clock: { ...widget.clock!, showDate: v } })}
                />
                <Switch
                  label="Timezone Badge"
                  checked={widget.clock.showTimezone}
                  onChange={(v) => onChange({ ...widget, clock: { ...widget.clock!, showTimezone: v } })}
                />
              </Section>
            )}

            <Section
              title="Typography"
              onApply={() => confirmApply("Typography")}
              onReset={() => {
                setApp({
                  fontFamily: "SF Pro Display",
                  typographyStyle: "minimal",
                  fontWeight: "light",
                  fontSize: 88,
                  dateFontSize: 16,
                  alignment: "center",
                });
                onNotify?.("Reset Typography");
              }}
            >
              <SelectRow
                label="Font"
                value={app.fontFamily}
                onChange={(fontFamily) => setApp({ fontFamily })}
              >
                {CURATED_FONTS.map((f) => (
                  <option key={f.id} value={f.family}>
                    {f.label} · {f.styleTag}
                  </option>
                ))}
              </SelectRow>
              <SelectRow
                label="Style"
                value={app.typographyStyle}
                onChange={(v) => setApp({ typographyStyle: v as TypographyStylePreset })}
              >
                <option value="minimal">Minimal</option>
                <option value="editorial">Editorial</option>
                <option value="technical">Technical</option>
                <option value="display">Display</option>
              </SelectRow>
              <SelectRow
                label="Weight"
                value={app.fontWeight}
                onChange={(v) => setApp({ fontWeight: v as FontWeightToken })}
              >
                {["ultralight", "thin", "light", "regular", "medium", "semibold", "bold", "heavy", "black"].map((w) => (
                  <option key={w} value={w}>
                    {w.charAt(0).toUpperCase() + w.slice(1)}
                  </option>
                ))}
              </SelectRow>
              <SliderRow
                label="Size"
                value={app.fontSize}
                display={`${app.fontSize} pt`}
                min={28}
                max={160}
                onChange={(fontSize) => setApp({ fontSize })}
              />
              <SegmentedControl<TextHorizontalAlignment>
                value={app.alignment}
                onChange={(alignment) => setApp({ alignment })}
                options={[
                  { value: "leading", label: "Left" },
                  { value: "center", label: "Center" },
                  { value: "trailing", label: "Right" },
                ]}
              />
            </Section>
          </>
        )}

        {tab === "glass" && (
          <>
            <Section
              title="Color Palette"
              action={
                <button
                  type="button"
                  onClick={onMatchWallpaper}
                  className="inline-flex items-center gap-1 rounded-md bg-white/[0.06] px-2 py-0.5 text-[10px] font-medium text-sky-300 transition hover:bg-white/[0.12]"
                >
                  <Sparkles className="h-2.5 w-2.5" /> Wallpaper
                </button>
              }
              onApply={() => confirmApply("Color Palette")}
              onReset={() => {
                setApp({
                  textColor: "#F5F7FA",
                  secondaryColor: "#A9B2C3",
                  accentColor: "#7DD3FC",
                  backgroundColor: "#0E1117",
                  borderColor: "#FFFFFF",
                  adaptiveWallpaper: false,
                });
                onNotify?.("Reset Color Palette");
              }}
            >
              <div className="grid grid-cols-2 gap-1.5">
                {COLOR_PALETTES.map((pal) => (
                  <button
                    key={pal.id}
                    type="button"
                    onClick={() =>
                      setApp({
                        textColor: pal.textColor,
                        secondaryColor: pal.secondaryColor,
                        accentColor: pal.accentColor,
                        backgroundColor: pal.backgroundColor,
                        borderColor: pal.borderColor,
                        adaptiveWallpaper: false,
                      })
                    }
                    className="flex items-center gap-2 rounded-lg border border-white/[0.06] bg-white/[0.02] px-2.5 py-1.5 text-left text-[11px] text-zinc-300 transition hover:border-white/[0.18] hover:bg-white/[0.05]"
                  >
                    <span className="h-3 w-3 shrink-0 rounded-full" style={{ backgroundColor: pal.accentColor }} />
                    <span className="truncate">{pal.name}</span>
                  </button>
                ))}
              </div>
              <Switch
                label="Auto-adapt to Wallpaper"
                checked={app.adaptiveWallpaper ?? false}
                onChange={(adaptiveWallpaper) => setApp({ adaptiveWallpaper })}
              />
              {wallpaperPalette && (
                <div className="flex items-center justify-between rounded-lg bg-white/[0.03] px-2.5 py-1.5 text-[10px] text-zinc-400">
                  <span>{wallpaperPalette.isLightWallpaper ? "Light" : "Dark"} wallpaper</span>
                  <div className="flex gap-1">
                    {[wallpaperPalette.textColor, wallpaperPalette.secondaryColor, wallpaperPalette.accentColor].map((hex) => (
                      <span key={hex} className="h-3 w-3 rounded-full border border-white/20" style={{ backgroundColor: hex }} />
                    ))}
                  </div>
                </div>
              )}
            </Section>

            <Section
              title="Custom Colors"
              onApply={() => confirmApply("Custom Colors", { ...widget, appearance: { ...app, adaptiveWallpaper: false } })}
              onReset={() => {
                setApp({
                  textColor: "#FFFFFF",
                  secondaryColor: "#E2E8F0",
                  accentColor: "#7DD3FC",
                  backgroundColor: "#0E1117",
                  borderColor: "#FFFFFF",
                  adaptiveWallpaper: false,
                });
                onNotify?.("Reset Custom Colors");
              }}
            >
              <ColorField label="Primary Text" value={app.textColor} onChange={(textColor) => setApp({ textColor, adaptiveWallpaper: false })} />
              <ColorField label="Date / Label" value={app.secondaryColor} onChange={(secondaryColor) => setApp({ secondaryColor, adaptiveWallpaper: false })} />
              <ColorField label="Accent / Glow" value={app.accentColor} onChange={(accentColor) => setApp({ accentColor, adaptiveWallpaper: false })} />
              <ColorField label="Glass Tint" value={app.backgroundColor} onChange={(backgroundColor) => setApp({ backgroundColor, adaptiveWallpaper: false })} />
              <ColorField label="Border Rim" value={app.borderColor} onChange={(borderColor) => setApp({ borderColor, adaptiveWallpaper: false })} />
            </Section>

            <Section
              title="Transparency & Glass"
              onApply={() =>
                confirmApply("Glass & Transparency", {
                  ...widget,
                  appearance: {
                    ...app,
                    blurMaterial: app.blurEnabled && app.blurMaterial === "none" ? "hud_window" : app.blurMaterial,
                  },
                })
              }
              onReset={() => {
                setApp({
                  opacity: 0.96,
                  backgroundOpacity: 0,
                  blurEnabled: false,
                  blurMaterial: "none",
                  borderWidth: 0,
                  cornerRadius: 20,
                  shadowEnabled: true,
                });
                onNotify?.("Reset Glass & Transparency");
              }}
            >
              <SliderRow
                label="Widget Opacity"
                value={app.opacity}
                display={`${Math.round(app.opacity * 100)}%`}
                min={0.15}
                max={1}
                step={0.01}
                onChange={(opacity) => setApp({ opacity })}
              />
              <SliderRow
                label="Background Tint"
                value={app.backgroundOpacity}
                display={app.backgroundOpacity === 0 ? "Transparent" : `${Math.round(app.backgroundOpacity * 100)}%`}
                min={0}
                max={0.92}
                step={0.02}
                onChange={(backgroundOpacity) => setApp({ backgroundOpacity })}
              />
              <Switch
                label="Liquid Glass Blur"
                checked={app.blurEnabled}
                onChange={(blurEnabled) =>
                  setApp({
                    blurEnabled,
                    blurMaterial: blurEnabled && app.blurMaterial === "none" ? "hud_window" : app.blurMaterial,
                  })
                }
              />
              <SelectRow
                label="Blur Material"
                value={app.blurMaterial}
                onChange={(v) => {
                  const mat = v as BlurMaterialToken;
                  setApp({
                    blurMaterial: mat,
                    blurEnabled: mat !== "none",
                  });
                }}
              >
                <option value="none">None</option>
                <option value="under_window">Under Window</option>
                <option value="hud_window">HUD Glass</option>
                <option value="popover">Popover Frost</option>
                <option value="sidebar">Sidebar Glass</option>
              </SelectRow>
              <SliderRow
                label="Border Width"
                value={app.borderWidth}
                display={`${app.borderWidth} px`}
                min={0}
                max={3}
                step={0.5}
                onChange={(borderWidth) => setApp({ borderWidth })}
              />
              <SliderRow
                label="Corner Radius"
                value={app.cornerRadius}
                display={`${app.cornerRadius} px`}
                min={0}
                max={64}
                onChange={(cornerRadius) => setApp({ cornerRadius })}
              />
              <Switch
                label="Drop Shadow"
                checked={app.shadowEnabled}
                onChange={(shadowEnabled) => setApp({ shadowEnabled })}
              />
            </Section>
          </>
        )}

        {tab === "motion" && (
          <>
            <Section
              title="Animation"
              onApply={() => confirmApply("Animation")}
              onReset={() => {
                setApp({ animation: "none", animationSpeed: 1.0 });
                onNotify?.("Reset Animation");
              }}
            >
              <div className="grid grid-cols-2 gap-1.5">
                {ANIMATION_PRESETS.map((preset) => {
                  const active = (app.animation ?? "none") === preset.id;
                  return (
                    <button
                      key={preset.id}
                      type="button"
                      onClick={() => setApp({ animation: preset.id })}
                      className={`flex flex-col items-start rounded-lg border px-2.5 py-2 text-left transition ${
                        active
                          ? "border-sky-400/70 bg-sky-400/12 text-white"
                          : "border-white/[0.06] bg-white/[0.02] text-zinc-300 hover:bg-white/[0.06]"
                      }`}
                    >
                      <span className="text-[12px] font-medium">{preset.label}</span>
                      <span className="text-[10px] text-zinc-500">{preset.meta}</span>
                    </button>
                  );
                })}
              </div>
              <SliderRow
                label="Speed"
                value={app.animationSpeed ?? 1.0}
                display={`${(app.animationSpeed ?? 1.0).toFixed(1)}×`}
                min={0.4}
                max={2.2}
                step={0.1}
                onChange={(animationSpeed) => setApp({ animationSpeed })}
              />
            </Section>

            <Section
              title="3D Perspective"
              onApply={() => confirmApply("3D Perspective")}
              onReset={() => {
                setApp({ enable3d: false, tiltX: 0, tiltY: 0, depth3d: 12 });
                onNotify?.("Reset 3D Perspective");
              }}
            >
              <Switch
                label="Enable 3D Tilt"
                checked={app.enable3d ?? false}
                onChange={(enable3d) => setApp({ enable3d })}
              />
              <SliderRow
                label="Tilt X"
                value={app.tiltX ?? 0}
                display={`${app.tiltX ?? 0}°`}
                min={-28}
                max={28}
                onChange={(tiltX) => setApp({ enable3d: true, tiltX })}
              />
              <SliderRow
                label="Tilt Y"
                value={app.tiltY ?? 0}
                display={`${app.tiltY ?? 0}°`}
                min={-28}
                max={28}
                onChange={(tiltY) => setApp({ enable3d: true, tiltY })}
              />
              <SliderRow
                label="Elevation Depth"
                value={app.depth3d ?? 12}
                display={`${app.depth3d ?? 12}`}
                min={0}
                max={40}
                onChange={(depth3d) => setApp({ enable3d: true, depth3d })}
              />
            </Section>
          </>
        )}

        {tab === "window" && (
          <>
            <Section
              title="Desktop Placement"
              onApply={() => confirmApply("Desktop Placement")}
              onReset={() => {
                onChange({
                  ...widget,
                  interaction: { ...widget.interaction, layer: "desktop", spaces: "all_spaces" },
                  position: { ...widget.position, x: 120, y: 120 },
                });
                onNotify?.("Reset Desktop Placement");
              }}
            >
              <SelectRow
                label="Window Layer"
                value={widget.interaction.layer}
                onChange={(v) =>
                  onChange({
                    ...widget,
                    interaction: { ...widget.interaction, layer: v as WindowLayerMode },
                  })
                }
              >
                <option value="wallpaper">Behind Icons</option>
                <option value="desktop">Desktop (Default)</option>
                <option value="floating">Floating Above Apps</option>
              </SelectRow>

              <SelectRow
                label="Spaces"
                value={widget.interaction.spaces}
                onChange={(v) =>
                  onChange({
                    ...widget,
                    interaction: { ...widget.interaction, spaces: v as SpacesMode },
                  })
                }
              >
                <option value="all_spaces">All Spaces</option>
                <option value="active_space">Active Space Only</option>
              </SelectRow>

              <div className="grid grid-cols-2 gap-2 text-[11px]">
                <div className="rounded-lg bg-white/[0.03] px-2.5 py-2">
                  <div className="text-zinc-500">Origin</div>
                  <div className="mt-0.5 font-mono text-zinc-200 tabular-nums">
                    {Math.round(widget.position.x)}, {Math.round(widget.position.y)}
                  </div>
                </div>
                <div className="rounded-lg bg-white/[0.03] px-2.5 py-2">
                  <div className="text-zinc-500">Size</div>
                  <div className="mt-0.5 font-mono text-zinc-200 tabular-nums">
                    {Math.round(widget.position.width)} × {Math.round(widget.position.height)}
                  </div>
                </div>
              </div>
            </Section>

            <Section
              title="Interaction"
              onApply={() => confirmApply("Interaction")}
              onReset={() => {
                onChange({
                  ...widget,
                  enabled: true,
                  interaction: { ...widget.interaction, clickThrough: false, locked: false },
                });
                onNotify?.("Reset Interaction");
              }}
            >
              <Switch
                label="Visible on Desktop"
                checked={widget.enabled}
                onChange={(enabled) => onChange({ ...widget, enabled })}
              />
              <Switch
                label="Click-Through Mode"
                checked={widget.interaction.clickThrough}
                onChange={(clickThrough) =>
                  onChange({ ...widget, interaction: { ...widget.interaction, clickThrough } })
                }
              />
              <Switch
                label="Lock Position"
                checked={widget.interaction.locked}
                onChange={(locked) =>
                  onChange({ ...widget, interaction: { ...widget.interaction, locked } })
                }
              />
            </Section>

            <Section title="Manage">
              <button
                type="button"
                disabled={!canDelete}
                onClick={onDelete}
                className="flex w-full items-center justify-center gap-2 rounded-lg border border-red-500/20 bg-red-500/[0.06] py-2 text-[12px] font-medium text-red-300 transition hover:bg-red-500/[0.14] disabled:cursor-not-allowed disabled:opacity-35"
              >
                <Trash2 className="h-3.5 w-3.5" /> Remove Widget
              </button>
            </Section>
          </>
        )}
      </div>
    </aside>
  );
}
