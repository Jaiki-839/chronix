import { useEffect, useState } from "react";
import { CURATED_FONTS } from "../presets";
import { FontWeightToken, SystemMetricsSnapshot, WidgetInstance } from "../types";
import { GeometricWeekday } from "./GeometricWeekday";

const WEIGHT_MAP: Record<FontWeightToken, number> = {
  ultralight: 100,
  thin: 200,
  light: 300,
  regular: 400,
  medium: 500,
  semibold: 600,
  bold: 700,
  heavy: 800,
  black: 900,
};

function hexToRgba(hex: string, alpha: number): string {
  const clean = hex.replace("#", "");
  if (clean.length !== 6) return `rgba(14,17,23,${alpha})`;
  const r = parseInt(clean.slice(0, 2), 16);
  const g = parseInt(clean.slice(2, 4), 16);
  const b = parseInt(clean.slice(4, 6), 16);
  return `rgba(${r}, ${g}, ${b}, ${alpha})`;
}

function formatBytes(bytes: number): string {
  const gb = bytes / 1073741824;
  if (gb >= 1) return `${gb.toFixed(1)} GB`;
  return `${Math.round(bytes / 1048576)} MB`;
}

function formatRate(bytesPerSec: number): string {
  if (bytesPerSec >= 1048576) return `${(bytesPerSec / 1048576).toFixed(1)} MB/s`;
  if (bytesPerSec >= 1024) return `${Math.round(bytesPerSec / 1024)} KB/s`;
  return `${Math.round(Math.max(0, bytesPerSec))} B/s`;
}

export function ClockPreview({
  widget,
  compact = false,
  metrics,
}: {
  widget: WidgetInstance;
  compact?: boolean;
  metrics?: SystemMetricsSnapshot | null;
}) {
  const [now, setNow] = useState(() => new Date());
  const clock = widget.clock;
  const app = widget.appearance;
  const skin = clock?.skinStyle ?? "standard";

  useEffect(() => {
    const showSeconds = clock?.showSeconds ?? false;
    let timer: ReturnType<typeof setTimeout>;
    const schedule = () => {
      const current = new Date();
      setNow(current);
      const delay = showSeconds
        ? Math.max(50, 1000 - current.getMilliseconds() + 4)
        : Math.max(100, (60 - current.getSeconds()) * 1000 - current.getMilliseconds() + 10);
      timer = setTimeout(schedule, delay);
    };
    schedule();
    return () => clearTimeout(timer);
  }, [clock?.showSeconds]);

  const tz = !clock?.timezone || clock.timezone === "system" ? undefined : clock.timezone;
  const hour24 =
    Number(new Intl.DateTimeFormat("en-US", { hour: "numeric", hour12: false, timeZone: tz }).format(now)) % 24;
  const minute = Number(new Intl.DateTimeFormat("en-US", { minute: "numeric", timeZone: tz }).format(now));
  const second = Number(new Intl.DateTimeFormat("en-US", { second: "numeric", timeZone: tz }).format(now));

  const hourDisplay = clock?.use24Hour
    ? String(hour24).padStart(2, "0")
    : String(hour24 % 12 === 0 ? 12 : hour24 % 12);
  const minDisplay = String(minute).padStart(2, "0");
  const secDisplay = String(second).padStart(2, "0");
  const timeText = clock?.showSeconds ? `${hourDisplay}:${minDisplay}:${secDisplay}` : `${hourDisplay}:${minDisplay}`;
  const amPm = !clock?.use24Hour && clock?.showAmPm ? (hour24 >= 12 ? "PM" : "AM") : null;
  const fullTime = amPm ? `${timeText} ${amPm}` : timeText;

  const weekdayUpper = new Intl.DateTimeFormat("en-US", { weekday: "long", timeZone: tz }).format(now).toUpperCase();
  const dayNum = new Intl.DateTimeFormat("en-US", { day: "numeric", timeZone: tz }).format(now);
  const monthUpper = new Intl.DateTimeFormat("en-US", { month: "long", timeZone: tz }).format(now).toUpperCase();
  const yearNum = new Intl.DateTimeFormat("en-US", { year: "numeric", timeZone: tz }).format(now);
  const mondDate = `${dayNum} ${monthUpper}, ${yearNum}.`;

  const dateLine =
    clock?.showDay || clock?.showDate
      ? new Intl.DateTimeFormat("en-US", {
          weekday: clock?.showDay ? "long" : undefined,
          month: clock?.showDate ? "long" : undefined,
          day: clock?.showDate ? "numeric" : undefined,
          year: clock?.showDate ? "numeric" : undefined,
          timeZone: tz,
        }).format(now)
      : "";

  const tzLabel = clock?.showTimezone ? tz ?? Intl.DateTimeFormat().resolvedOptions().timeZone : null;

  const matchedFont = CURATED_FONTS.find((f) => f.family.toLowerCase() === app.fontFamily.toLowerCase());
  const fontStack =
    matchedFont?.cssStack ??
    (app.typographyStyle === "technical" || app.fontFamily === "SF Mono"
      ? '"SF Mono", ui-monospace, Menlo, monospace'
      : app.typographyStyle === "editorial"
        ? 'Georgia, "New York", serif'
        : `"${app.fontFamily}", -apple-system, BlinkMacSystemFont, sans-serif`);

  const enable3d = app.enable3d ?? false;
  const tiltX = app.tiltX ?? 0;
  const tiltY = app.tiltY ?? 0;
  const depth3d = app.depth3d ?? 12;
  const transform3d = enable3d
    ? `perspective(900px) rotateX(${tiltX}deg) rotateY(${tiltY}deg) scale(${Math.max(0.86, 1 - (Math.abs(tiltX) + Math.abs(tiltY)) * 0.004)})`
    : undefined;
  const elevationShadow = enable3d
    ? `${(-tiltY * depth3d * 0.04).toFixed(1)}px ${Math.max(4, depth3d * 0.65).toFixed(1)}px ${Math.max(12, depth3d * 1.4).toFixed(1)}px rgba(0,0,0,0.48)`
    : undefined;

  const animPreset = app.animation ?? "none";
  const animSpeed = Math.max(0.35, Math.min(2.5, app.animationSpeed ?? 1.0));
  const animStyle: React.CSSProperties = {};
  let shimmerClass = "";
  if (animPreset === "float") {
    animStyle.animation = `chronix-float ${(2.8 / animSpeed).toFixed(2)}s ease-in-out infinite`;
  } else if (animPreset === "breathe") {
    animStyle.animation = `chronix-breathe ${(3.2 / animSpeed).toFixed(2)}s ease-in-out infinite`;
  } else if (animPreset === "pulse_glow") {
    animStyle.animation = `chronix-pulse-glow ${(2.2 / animSpeed).toFixed(2)}s ease-in-out infinite`;
  } else if (animPreset === "sway") {
    animStyle.animation = `chronix-sway ${(4.2 / animSpeed).toFixed(2)}s ease-in-out infinite`;
  } else if (animPreset === "tilt_drift") {
    animStyle.animation = `chronix-tilt-drift ${(7.2 / animSpeed).toFixed(2)}s ease-in-out infinite`;
  } else if (animPreset === "spring_fade") {
    animStyle.animation = `chronix-spring-fade ${(0.65 / animSpeed).toFixed(2)}s cubic-bezier(0.22, 1, 0.36, 1) both`;
  } else if (animPreset === "shimmer") {
    shimmerClass = "chronix-anim-shimmer overflow-hidden";
    (animStyle as Record<string, string>)["--chronix-dur"] = `${(2.8 / animSpeed).toFixed(2)}s`;
  }

  const shadowCss = app.shadowEnabled ? `0 2px ${app.shadowRadius}px rgba(0,0,0,${app.shadowOpacity})` : "none";
  const alignClass =
    app.alignment === "center"
      ? "items-center text-center"
      : app.alignment === "trailing"
        ? "items-end text-right"
        : "items-start text-left";

  const secondDeg = second * 6;
  const minuteDeg = minute * 6 + second * 0.1;
  const hourDeg = (hour24 % 12) * 30 + minute * 0.5;
  const showAnalog = clock?.mode === "analog" || clock?.mode === "hybrid";
  const showDigital = clock?.mode !== "analog";

  const wallpaperBg =
    "bg-[radial-gradient(ellipse_at_50%_75%,_rgba(251,191,116,0.22)_0%,_rgba(14,116,144,0.28)_34%,_rgba(15,23,42,0.92)_72%,_#090d16_100%)]";

  const blurPx = !app.blurEnabled
    ? 0
    : app.blurMaterial === "popover"
      ? 28
      : app.blurMaterial === "hud_window"
        ? 22
        : app.blurMaterial === "sidebar"
          ? 18
          : app.blurMaterial === "under_window"
            ? 12
            : 20;

  return (
    <div
      className={`relative flex w-full items-center justify-center overflow-hidden rounded-2xl border border-white/10 ${wallpaperBg} ${
        compact ? "min-h-[156px] p-5" : "min-h-[260px] p-8"
      }`}
    >
      <div className="pointer-events-none absolute inset-0 opacity-25 [background-image:radial-gradient(rgba(125,211,252,0.22)_1px,transparent_1px)] [background-size:20px_20px]" />

      <div
        className={`relative flex max-w-full flex-col items-center justify-center transition-all duration-200 ${shimmerClass}`}
        style={{
          opacity: app.opacity,
          padding: compact ? "14px 18px" : `${Math.min(app.padding, 36)}px`,
          borderRadius: `${app.cornerRadius}px`,
          backgroundColor: hexToRgba(app.backgroundColor, app.backgroundOpacity),
          border: app.borderWidth > 0 ? `${app.borderWidth}px solid ${hexToRgba(app.borderColor, 0.42)}` : "none",
          backdropFilter: blurPx > 0 ? `blur(${blurPx}px) saturate(145%)` : "none",
          WebkitBackdropFilter: blurPx > 0 ? `blur(${blurPx}px) saturate(145%)` : "none",
          transform: transform3d,
          transformStyle: enable3d ? "preserve-3d" : undefined,
          boxShadow: elevationShadow,
          fontFamily: fontStack,
          ...animStyle,
        }}
      >
        {widget.kind !== "clock" && (() => {
          const cardBase = "flex w-full min-w-[240px] flex-col gap-2 text-left";
          if (widget.kind === "ram" || widget.kind === "cpu" || widget.kind === "storage" || widget.kind === "battery" || widget.kind === "network") {
            let label = widget.kind.toUpperCase();
            let value = "Waiting…";
            let subtitle = "Live macOS telemetry";
            let frac = 0;

            if (metrics) {
              if (widget.kind === "cpu") {
                label = `CPU · ${metrics.cpuCores} CORES`;
                value = `${metrics.cpuPercent.toFixed(1)}%`;
                subtitle = "Mach host_processor_info";
                frac = metrics.cpuPercent / 100;
              } else if (widget.kind === "ram") {
                label = "MEMORY · UNIFIED";
                value = `${metrics.ramPercent.toFixed(0)}%`;
                subtitle = `${formatBytes(metrics.ramUsedBytes)} / ${formatBytes(metrics.ramTotalBytes)}`;
                frac = metrics.ramPercent / 100;
              } else if (widget.kind === "storage") {
                label = "STORAGE · APFS";
                value = formatBytes(metrics.storageFreeBytes);
                subtitle = `free of ${formatBytes(metrics.storageTotalBytes)}`;
                frac = metrics.storageUsedPercent / 100;
              } else if (widget.kind === "battery") {
                label = metrics.batteryPresent ? "BATTERY · IOKIT" : "POWER";
                value = metrics.batteryPresent && metrics.batteryPercent !== null ? `${metrics.batteryPercent}%` : "AC";
                subtitle = metrics.batteryPresent ? (metrics.batteryCharging ? "Charging" : "On Battery") : "Desktop power source";
                frac = metrics.batteryPresent && metrics.batteryPercent !== null ? metrics.batteryPercent / 100 : 1;
              } else if (widget.kind === "network") {
                label = "NETWORK · SYSCTL64";
                value = `↓ ${formatRate(metrics.networkRxBytesPerSec)}`;
                subtitle = `↑ ${formatRate(metrics.networkTxBytesPerSec)}`;
                frac = Math.min(1, metrics.networkRxBytesPerSec / (25 * 1048576));
              }
            }

            return (
              <div className={cardBase}>
                <div className="flex items-start justify-between gap-4">
                  <div>
                    <div className="text-[10px] font-semibold tracking-[0.2em]" style={{ color: app.secondaryColor }}>
                      {label}
                    </div>
                    <div className="mt-1 text-3xl font-light tabular-nums" style={{ color: app.textColor, textShadow: shadowCss }}>
                      {value}
                    </div>
                  </div>
                  <svg width="44" height="44" viewBox="0 0 44 44" className="shrink-0">
                    <circle cx="22" cy="22" r="18" fill="none" stroke="rgba(255,255,255,0.12)" strokeWidth="3.2" />
                    <circle
                      cx="22"
                      cy="22"
                      r="18"
                      fill="none"
                      stroke={app.accentColor}
                      strokeWidth="3.2"
                      strokeLinecap="round"
                      strokeDasharray={`${Math.max(3, 2 * Math.PI * 18 * frac)} ${2 * Math.PI * 18}`}
                      transform="rotate(-90 22 22)"
                    />
                  </svg>
                </div>
                <div className="text-xs" style={{ color: app.secondaryColor }}>
                  {subtitle}
                </div>
                <div className="mt-1 h-1.5 w-full overflow-hidden rounded-full bg-white/15">
                  <div className="h-full rounded-full transition-all duration-300" style={{ width: `${Math.max(3, Math.min(100, frac * 100))}%`, backgroundColor: app.accentColor }} />
                </div>
              </div>
            );
          }

          if (widget.kind === "date") {
            return (
              <div className="flex flex-col items-start text-left">
                <div className="text-xs font-semibold tracking-[0.26em]" style={{ color: app.accentColor }}>
                  {weekdayUpper}
                </div>
                <div className="mt-1.5 text-3xl font-light" style={{ color: app.textColor, textShadow: shadowCss }}>
                  {dayNum} {monthUpper.charAt(0) + monthUpper.slice(1).toLowerCase()}, {yearNum}
                </div>
              </div>
            );
          }

          if (widget.kind === "calendar") {
            const first = new Date(now.getFullYear(), now.getMonth(), 1);
            const daysInMonth = new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate();
            const todayNum = now.getDate();
            const offset = first.getDay();
            return (
              <div className="w-[240px]">
                <div className="mb-2 text-[11px] font-semibold tracking-[0.2em]" style={{ color: app.accentColor }}>
                  {monthUpper} {yearNum}
                </div>
                <div className="grid grid-cols-7 gap-1 text-center text-[10px]">
                  {["S", "M", "T", "W", "T", "F", "S"].map((d, i) => (
                    <span key={i} className="font-semibold opacity-60" style={{ color: app.secondaryColor }}>{d}</span>
                  ))}
                  {Array.from({ length: offset }).map((_, i) => <span key={`e-${i}`} />)}
                  {Array.from({ length: daysInMonth }).map((_, i) => {
                    const day = i + 1;
                    const isToday = day === todayNum;
                    return (
                      <span
                        key={day}
                        className="flex h-6 w-6 items-center justify-center rounded-full tabular-nums"
                        style={isToday ? { backgroundColor: app.accentColor, color: "#090B10", fontWeight: 700 } : { color: app.textColor }}
                      >
                        {day}
                      </span>
                    );
                  })}
                </div>
              </div>
            );
          }

          if (widget.kind === "countdown") {
            const target = new Date(widget.data?.countdownTarget ?? "2027-01-01T00:00:00Z");
            const diff = Math.max(0, target.getTime() - now.getTime()) / 1000;
            const days = Math.floor(diff / 86400);
            const hours = Math.floor((diff % 86400) / 3600);
            const mins = Math.floor((diff % 3600) / 60);
            return (
              <div className={cardBase}>
                <div className="text-[10px] font-semibold tracking-[0.22em]" style={{ color: app.accentColor }}>
                  {(widget.data?.countdownTitle ?? "COUNTDOWN").toUpperCase()}
                </div>
                <div className="text-3xl font-light tabular-nums" style={{ color: app.textColor }}>
                  {days}d {String(hours).padStart(2, "0")}h {String(mins).padStart(2, "0")}m
                </div>
                <div className="text-xs" style={{ color: app.secondaryColor }}>
                  Target: {target.toDateString()}
                </div>
              </div>
            );
          }

          if (widget.kind === "custom_text") {
            return (
              <div className="flex flex-col text-center">
                {widget.data?.customSubtitle && (
                  <div className="mb-1 text-[10px] font-semibold tracking-[0.24em]" style={{ color: app.accentColor }}>
                    {widget.data.customSubtitle.toUpperCase()}
                  </div>
                )}
                <div className="text-2xl font-light" style={{ color: app.textColor, textShadow: shadowCss }}>
                  {widget.data?.customText ?? "Your desktop. Your rules."}
                </div>
              </div>
            );
          }

          return (
            <div className={cardBase}>
              <div className="text-[10px] font-semibold tracking-[0.22em]" style={{ color: app.accentColor }}>
                {(widget.data?.weatherCity ?? "WEATHER").toUpperCase()}
              </div>
              <div className="text-2xl font-light" style={{ color: app.textColor }}>Live on desktop</div>
              <div className="text-xs" style={{ color: app.secondaryColor }}>Open-Meteo HTTPS (auto offline fallback)</div>
            </div>
          );
        })()}

        {widget.kind === "clock" && showAnalog && (
          <div className={clock?.mode === "hybrid" ? "flex flex-row items-center gap-6" : ""}>
            <svg
              width={clock?.mode === "analog" ? (compact ? 110 : 156) : compact ? 74 : 112}
              height={clock?.mode === "analog" ? (compact ? 110 : 156) : compact ? 74 : 112}
              viewBox="0 0 120 120"
              className="shrink-0"
            >
              <circle
                cx="60"
                cy="60"
                r="54"
                fill={hexToRgba(app.backgroundColor, Math.max(0.2, app.backgroundOpacity))}
                stroke={hexToRgba(app.textColor, 0.28)}
                strokeWidth="1.5"
              />
              {Array.from({ length: 12 }).map((_, i) => (
                <line
                  key={i}
                  x1="60"
                  y1="10"
                  x2="60"
                  y2={i % 3 === 0 ? "18" : "14"}
                  stroke={hexToRgba(app.textColor, i % 3 === 0 ? 0.8 : 0.4)}
                  strokeWidth={i % 3 === 0 ? 2 : 1.2}
                  strokeLinecap="round"
                  transform={`rotate(${i * 30} 60 60)`}
                />
              ))}
              <line x1="60" y1="64" x2="60" y2="34" stroke={app.textColor} strokeWidth="3.2" strokeLinecap="round" transform={`rotate(${hourDeg} 60 60)`} />
              <line x1="60" y1="66" x2="60" y2="21" stroke={app.textColor} strokeWidth="2.2" strokeLinecap="round" transform={`rotate(${minuteDeg} 60 60)`} />
              {clock?.showSeconds && (
                <line x1="60" y1="70" x2="60" y2="18" stroke={app.accentColor} strokeWidth="1.2" strokeLinecap="round" transform={`rotate(${secondDeg} 60 60)`} />
              )}
              <circle cx="60" cy="60" r="3" fill={clock?.showSeconds ? app.accentColor : app.textColor} />
            </svg>
          </div>
        )}

        {widget.kind === "clock" && showDigital && !showAnalog && (skin === "mond" || skin === "anurati") && (
          <div className="flex flex-col items-center text-center">
            <GeometricWeekday
              text={weekdayUpper}
              color={app.textColor}
              stencil={skin === "anurati"}
              height={compact ? 26 : 44}
              tracking={skin === "anurati" ? 90 : 72}
              shadow={app.shadowEnabled ? `0 2px ${Math.round(app.shadowRadius * 0.7)}px rgba(0,0,0,${app.shadowOpacity})` : undefined}
            />
            <div
              className={compact ? "mt-2 text-[10px]" : "mt-3.5 text-sm"}
              style={{
                color: app.secondaryColor,
                letterSpacing: skin === "anurati" ? "0.32em" : "0.24em",
                fontWeight: 500,
                textShadow: shadowCss,
              }}
            >
              {skin === "anurati" ? (dateLine || mondDate).toUpperCase() : mondDate}
            </div>
            <div
              className={compact ? "mt-1 text-[11px]" : "mt-2 text-sm"}
              style={{
                color: skin === "anurati" ? app.accentColor : app.textColor,
                letterSpacing: skin === "anurati" ? "0.2em" : "0.14em",
                fontVariantNumeric: "tabular-nums",
                opacity: 0.9,
                textShadow: shadowCss,
              }}
            >
              {skin === "anurati"
                ? [fullTime, tzLabel].filter(Boolean).join("  ·  ")
                : `- ${[fullTime, tzLabel].filter(Boolean).join("  ·  ")} -`}
            </div>
          </div>
        )}

        {widget.kind === "clock" && showDigital && !showAnalog && skin === "elegance" && (
          <div className="flex items-center gap-5">
            <div
              className="leading-none"
              style={{
                fontFamily: fontStack,
                fontSize: compact ? "38px" : `${Math.min(app.fontSize, 76)}px`,
                fontWeight: WEIGHT_MAP[app.fontWeight],
                color: app.textColor,
                letterSpacing: `${app.letterSpacing}px`,
                fontVariantNumeric: "tabular-nums",
                textShadow: shadowCss,
              }}
            >
              {timeText}
            </div>
            <div className="h-12 w-[1.5px] rounded-full" style={{ backgroundColor: app.accentColor, opacity: 0.78 }} />
            <div className="flex flex-col text-left">
              <div
                className={compact ? "text-xs font-semibold tracking-[0.22em]" : "text-sm font-semibold tracking-[0.26em]"}
                style={{ color: app.textColor, textShadow: shadowCss }}
              >
                {weekdayUpper}
              </div>
              <div
                className={compact ? "mt-1 text-[9px] tracking-[0.14em]" : "mt-1 text-xs tracking-[0.16em]"}
                style={{ color: app.secondaryColor }}
              >
                {[mondDate, amPm, tzLabel].filter(Boolean).join("  ·  ")}
              </div>
            </div>
          </div>
        )}

        {widget.kind === "clock" && showDigital && !showAnalog && skin === "simple_clean" && (
          <div className="flex flex-col items-start text-left">
            <div
              className={compact ? "text-lg font-bold tracking-[0.24em]" : "text-3xl font-bold tracking-[0.28em]"}
              style={{ color: app.textColor, textShadow: shadowCss }}
            >
              {weekdayUpper}
            </div>
            <div className="my-2 h-[2px] w-24 rounded-full" style={{ backgroundColor: app.accentColor }} />
            <div
              className={compact ? "text-[10px] tracking-[0.12em]" : "text-xs tracking-[0.16em]"}
              style={{ color: app.secondaryColor, fontVariantNumeric: "tabular-nums" }}
            >
              {[mondDate, fullTime, tzLabel].filter(Boolean).join("   |   ")}
            </div>
          </div>
        )}

        {widget.kind === "clock" && showDigital && !showAnalog && skin === "neon_horizon" && (
          <div className="flex flex-col items-center text-center">
            <div
              className="leading-none"
              style={{
                fontFamily: '"SF Mono", ui-monospace, monospace',
                fontSize: compact ? "34px" : `${Math.min(app.fontSize, 66)}px`,
                fontWeight: 600,
                color: app.textColor,
                letterSpacing: "0.06em",
                fontVariantNumeric: "tabular-nums",
                textShadow: `0 0 18px ${hexToRgba(app.accentColor, 0.7)}`,
              }}
            >
              {timeText}
            </div>
            <div
              className="my-2.5 h-[2px] w-36 rounded-full"
              style={{
                backgroundColor: app.accentColor,
                boxShadow: `0 0 12px ${app.accentColor}`,
              }}
            />
            <div
              className={compact ? "text-[9px] tracking-[0.18em]" : "text-[11px] tracking-[0.22em]"}
              style={{ color: app.secondaryColor, fontFamily: '"SF Mono", ui-monospace, monospace' }}
            >
              {[weekdayUpper, mondDate, amPm, tzLabel].filter(Boolean).join("  ·  ")}
            </div>
          </div>
        )}

        {widget.kind === "clock" && showDigital && !showAnalog && skin === "horizon_split" && (
          <div className="flex items-center gap-4 sm:gap-6">
            <div
              className="leading-none"
              style={{
                fontSize: compact ? "38px" : `${Math.min(app.fontSize, 82)}px`,
                fontWeight: 200,
                color: app.textColor,
                fontVariantNumeric: "tabular-nums",
                textShadow: shadowCss,
              }}
            >
              {hourDisplay}
            </div>
            <div className="flex flex-col items-center border-y border-white/25 px-3 py-1.5 text-center">
              <div className={compact ? "text-[9px] font-semibold tracking-[0.26em]" : "text-xs font-semibold tracking-[0.28em]"} style={{ color: app.accentColor }}>
                {weekdayUpper.slice(0, 3)}
              </div>
              <div className={compact ? "mt-0.5 text-[8px] tracking-[0.14em]" : "mt-1 text-[10px] tracking-[0.18em]"} style={{ color: app.secondaryColor }}>
                {mondDate}
              </div>
            </div>
            <div
              className="leading-none"
              style={{
                fontSize: compact ? "38px" : `${Math.min(app.fontSize, 82)}px`,
                fontWeight: 200,
                color: app.textColor,
                fontVariantNumeric: "tabular-nums",
                textShadow: shadowCss,
              }}
            >
              {minDisplay}
            </div>
          </div>
        )}

        {widget.kind === "clock" && showDigital && !showAnalog && skin === "orbit_minimal" && (() => {
          const sz = compact ? 116 : 186;
          const minFrac = minute / 60 + second / 3600;
          const hrFrac = (hour24 % 12) / 12 + minute / 720;
          const secFrac = second / 60;
          const ring = (r: number, frac: number, sw: number, color: string) => {
            const c = 2 * Math.PI * r;
            return (
              <>
                <circle cx="100" cy="100" r={r} fill="none" stroke="rgba(255,255,255,0.1)" strokeWidth={sw} />
                <circle
                  cx="100"
                  cy="100"
                  r={r}
                  fill="none"
                  stroke={color}
                  strokeWidth={sw}
                  strokeLinecap="round"
                  strokeDasharray={`${Math.max(4, c * frac)} ${c}`}
                  transform="rotate(-90 100 100)"
                />
              </>
            );
          };
          return (
            <div className="relative flex items-center justify-center" style={{ width: sz, height: sz }}>
              <svg viewBox="0 0 200 200" className="h-full w-full">
                {ring(88, minFrac, 5, app.accentColor)}
                {ring(72, hrFrac, 3.6, app.textColor)}
                {clock?.showSeconds && ring(58, secFrac, 2.2, app.secondaryColor)}
              </svg>
              <div className="absolute flex flex-col items-center text-center">
                <div className={compact ? "text-base font-light" : "text-2xl font-light"} style={{ color: app.textColor, fontVariantNumeric: "tabular-nums" }}>
                  {timeText}
                </div>
                <div className="text-[9px] font-semibold tracking-[0.22em]" style={{ color: app.accentColor }}>
                  {weekdayUpper.slice(0, 3)}{amPm ? ` · ${amPm}` : ""}
                </div>
              </div>
            </div>
          );
        })()}

        {widget.kind === "clock" && showDigital && !showAnalog && skin === "chrono_editorial" && (
          <div className="flex flex-col items-center text-center">
            <div
              className="leading-none"
              style={{
                fontFamily: 'Georgia, "New York", serif',
                fontSize: compact ? "38px" : `${Math.min(app.fontSize, 82)}px`,
                fontWeight: 300,
                color: app.textColor,
                letterSpacing: "-0.03em",
                textShadow: shadowCss,
              }}
            >
              {timeText}
            </div>
            <div
              className={`mt-3 rounded-full border border-white/20 bg-white/[0.08] font-semibold uppercase tracking-[0.2em] ${
                compact ? "px-3 py-1 text-[8px]" : "px-4 py-1.5 text-[10px]"
              }`}
              style={{ color: app.accentColor }}
            >
              {weekdayUpper} &bull; {mondDate}
            </div>
          </div>
        )}

        {widget.kind === "clock" && showDigital && !showAnalog && skin === "glass_dock" && (
          <div className="flex items-center gap-3.5">
            <span className="h-2.5 w-2.5 rounded-full shadow-lg" style={{ backgroundColor: app.accentColor, boxShadow: `0 0 10px ${app.accentColor}` }} />
            <span className={compact ? "text-base font-semibold" : "text-xl font-semibold"} style={{ color: app.textColor, fontVariantNumeric: "tabular-nums" }}>
              {fullTime}
            </span>
            <span className="h-5 w-[1px] bg-white/20" />
            <span className={compact ? "text-[10px] tracking-[0.12em]" : "text-xs tracking-[0.14em]"} style={{ color: app.secondaryColor }}>
              {weekdayUpper.slice(0, 3)} &middot; {mondDate}
            </span>
          </div>
        )}

        {widget.kind === "clock" && showDigital && (skin === "standard" || showAnalog) && (
          <div className={`flex flex-col ${alignClass}`}>
            <div
              className="leading-none"
              style={{
                fontFamily: fontStack,
                fontSize: compact ? "38px" : `${Math.min(app.fontSize, 88)}px`,
                fontWeight: WEIGHT_MAP[app.fontWeight],
                color: app.textColor,
                letterSpacing: `${app.letterSpacing}px`,
                fontVariantNumeric: clock?.tabularDigits ? "tabular-nums" : "normal",
                textShadow: shadowCss,
              }}
            >
              {timeText}
              {amPm && (
                <span
                  className="ml-2 tracking-wider"
                  style={{ fontSize: compact ? "11px" : `${Math.max(12, Math.min(app.fontSize, 88) * 0.24)}px`, color: app.accentColor, fontWeight: 600 }}
                >
                  {amPm}
                </span>
              )}
            </div>
            {(dateLine || tzLabel) && (
              <div
                className={app.typographyStyle === "technical" ? "uppercase tracking-wider" : ""}
                style={{
                  marginTop: `${app.lineSpacing}px`,
                  fontSize: compact ? "10px" : `${app.dateFontSize}px`,
                  color: app.secondaryColor,
                  fontFamily: app.typographyStyle === "technical" ? '"SF Mono", ui-monospace, monospace' : undefined,
                  textShadow: shadowCss,
                }}
              >
                {[dateLine, tzLabel].filter(Boolean).join("  ·  ")}
              </div>
            )}
          </div>
        )}
      </div>
    </div>
  );
}
