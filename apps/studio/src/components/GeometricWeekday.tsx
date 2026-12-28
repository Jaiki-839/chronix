import React from "react";

const GLYPH_PATHS: Record<string, (stencil: boolean) => React.ReactNode> = {
  A: () => <path d="M8 94 L50 8 L92 94" />,
  D: (stencil) => (
    <>
      <path d="M18 8 L48 8 C98 8 98 94 48 94 L18 94" />
      {!stencil && <path d="M18 34 L18 68" />}
    </>
  ),
  E: () => <path d="M16 8 L84 8 M16 51 L68 51 M16 94 L84 94" />,
  F: () => <path d="M20 94 L20 8 L84 8 M38 52 L72 52" />,
  H: () => <path d="M16 8 L16 94 M84 8 L84 94 M32 51 L68 51" />,
  I: () => <path d="M50 8 L50 94" />,
  M: () => <path d="M8 94 L8 8 L50 56 L92 8 L92 94" />,
  N: () => <path d="M14 94 L14 8 L86 94 L86 8" />,
  O: () => <ellipse cx="50" cy="51" rx="42" ry="43" />,
  R: () => (
    <>
      <path d="M18 8 L56 8 C92 8 92 54 56 54 L26 54 M50 54 L84 94" />
      <path d="M18 34 L18 94" />
    </>
  ),
  S: () => <path d="M84 16 C54 0 12 6 16 28 C16 44 32 48 52 51 C72 54 88 58 86 74 C86 96 42 100 14 84" />,
  T: (stencil) => <path d={`M8 8 L92 8 M50 ${stencil ? 26 : 20} L50 94`} />,
  U: () => <path d="M16 8 L16 56 C16 102 84 102 84 56 L84 8" />,
  W: () => <path d="M4 8 L26 94 L50 42 L74 94 L96 8" />,
  Y: (stencil) => <path d={`M10 8 L50 54 L90 8 M50 ${stencil ? 66 : 54} L50 94`} />,
};

interface GeometricWeekdayProps {
  text: string;
  color: string;
  stencil?: boolean;
  height?: number;
  tracking?: number;
  shadow?: string;
}

export function GeometricWeekday({
  text,
  color,
  stencil = false,
  height = 44,
  tracking = 72,
  shadow,
}: GeometricWeekdayProps) {
  const letters = text.toUpperCase().split("");
  const glyphW = 78;
  const totalW = letters.length * glyphW + Math.max(0, letters.length - 1) * tracking;
  const strokeW = stencil ? 8.5 : 11.5;

  return (
    <svg
      viewBox={`0 0 ${totalW} 102`}
      style={{
        height: `${height}px`,
        maxWidth: "100%",
        width: "auto",
        filter: shadow ? `drop-shadow(${shadow})` : undefined,
      }}
      aria-label={text}
      role="img"
    >
      {letters.map((ch, idx) => {
        const render = GLYPH_PATHS[ch];
        if (!render) return null;
        return (
          <g
            key={`${ch}-${idx}`}
            transform={`translate(${idx * (glyphW + tracking)} 0)`}
            fill="none"
            stroke={color}
            strokeWidth={strokeW}
            strokeLinecap="round"
            strokeLinejoin="round"
          >
            {render(stencil)}
          </g>
        );
      })}
    </svg>
  );
}
