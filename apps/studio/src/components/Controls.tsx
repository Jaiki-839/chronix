import React from "react";

export function Section({
  title,
  action,
  onApply,
  onReset,
  children,
}: {
  title: string;
  action?: React.ReactNode;
  onApply?: () => void;
  onReset?: () => void;
  children: React.ReactNode;
}) {
  return (
    <div className="space-y-3 border-b border-white/[0.06] pb-5 last:border-b-0 last:pb-0">
      <div className="flex items-center justify-between gap-2">
        <h3 className="text-[11px] font-medium tracking-wide text-zinc-400">{title}</h3>
        {action}
      </div>
      <div className="space-y-3">{children}</div>
      {(onApply || onReset) && (
        <div className="flex items-center justify-end gap-1.5 pt-1">
          {onReset && (
            <button
              type="button"
              onClick={onReset}
              className="rounded-md border border-white/[0.08] bg-white/[0.03] px-2.5 py-1 text-[11px] font-medium text-zinc-300 transition hover:bg-white/[0.08] hover:text-white"
            >
              Reset
            </button>
          )}
          {onApply && (
            <button
              type="button"
              onClick={onApply}
              className="rounded-md bg-sky-400 px-3 py-1 text-[11px] font-semibold text-zinc-950 transition hover:bg-sky-300"
            >
              Apply
            </button>
          )}
        </div>
      )}
    </div>
  );
}

export function Switch({
  label,
  checked,
  onChange,
}: {
  label?: string;
  checked: boolean;
  onChange: (value: boolean) => void;
}) {
  return (
    <div className={`flex items-center ${label ? "justify-between gap-3" : "justify-end"}`}>
      {label && <span className="text-[12px] text-zinc-200">{label}</span>}
      <button
        type="button"
        role="switch"
        aria-checked={checked}
        onClick={() => onChange(!checked)}
        className={`relative h-[18px] w-[32px] shrink-0 rounded-full transition-colors ${
          checked ? "bg-sky-400" : "bg-white/[0.14]"
        }`}
      >
        <span
          className={`absolute top-[2px] h-[14px] w-[14px] rounded-full bg-white shadow transition-transform ${
            checked ? "translate-x-[16px]" : "translate-x-[2px]"
          }`}
        />
      </button>
    </div>
  );
}

export function SliderRow({
  label,
  value,
  display,
  min,
  max,
  step = 1,
  onChange,
}: {
  label: string;
  value: number;
  display: string;
  min: number;
  max: number;
  step?: number;
  onChange: (value: number) => void;
}) {
  return (
    <div className="space-y-1.5">
      <div className="flex items-center justify-between text-[12px]">
        <span className="text-zinc-300">{label}</span>
        <span className="font-mono text-[11px] text-zinc-400 tabular-nums">{display}</span>
      </div>
      <input
        type="range"
        min={min}
        max={max}
        step={step}
        value={value}
        onChange={(e) => onChange(Number(e.target.value))}
        className="studio-slider w-full"
      />
    </div>
  );
}

export function SelectRow({
  label,
  value,
  onChange,
  children,
}: {
  label: string;
  value: string;
  onChange: (value: string) => void;
  children: React.ReactNode;
}) {
  return (
    <div className="flex items-center justify-between gap-3">
      <span className="text-[12px] text-zinc-300">{label}</span>
      <select value={value} onChange={(e) => onChange(e.target.value)} className="studio-select max-w-[190px]">
        {children}
      </select>
    </div>
  );
}

export function ColorField({
  label,
  value,
  onChange,
}: {
  label: string;
  value: string;
  onChange: (value: string) => void;
}) {
  return (
    <label className="flex cursor-pointer items-center justify-between rounded-lg border border-white/[0.06] bg-white/[0.02] px-2.5 py-1.5 transition hover:border-white/[0.14]">
      <span className="text-[12px] text-zinc-300">{label}</span>
      <div className="flex items-center gap-2">
        <span className="font-mono text-[10px] uppercase text-zinc-500">{value}</span>
        <input
          type="color"
          value={value}
          onChange={(e) => onChange(e.target.value)}
          className="h-5 w-5 cursor-pointer rounded border border-white/15 bg-transparent p-0"
        />
      </div>
    </label>
  );
}

export function SegmentedControl<T extends string>({
  options,
  value,
  onChange,
}: {
  options: { value: T; label: string }[];
  value: T;
  onChange: (value: T) => void;
}) {
  return (
    <div className="grid auto-cols-fr grid-flow-col rounded-lg bg-white/[0.06] p-0.5">
      {options.map((opt) => {
        const active = value === opt.value;
        return (
          <button
            key={opt.value}
            type="button"
            onClick={() => onChange(opt.value)}
            className={`rounded-md px-2 py-1 text-[11px] font-medium transition ${
              active
                ? "bg-[#272b34] text-white shadow-sm"
                : "text-zinc-400 hover:text-zinc-200"
            }`}
          >
            {opt.label}
          </button>
        );
      })}
    </div>
  );
}
