export interface CuratedFont {
  id: string;
  label: string;
  family: string;
  styleTag: string;
  cssStack: string;
}

export const CURATED_FONTS: CuratedFont[] = [
  { id: "sf-pro", label: "SF Pro Display", family: "SF Pro Display", styleTag: "Clean Modern", cssStack: '"SF Pro Display", -apple-system, system-ui, sans-serif' },
  { id: "sf-mono", label: "SF Mono", family: "SF Mono", styleTag: "Tech Mono", cssStack: '"SF Mono", ui-monospace, Menlo, monospace' },
  { id: "avenir-next", label: "Avenir Next", family: "Avenir Next", styleTag: "Geometric", cssStack: '"Avenir Next", -apple-system, sans-serif' },
  { id: "futura", label: "Futura", family: "Futura", styleTag: "Futuristic", cssStack: '"Futura", "Avenir Next", sans-serif' },
  { id: "helvetica-neue", label: "Helvetica Neue", family: "Helvetica Neue", styleTag: "Swiss Minimal", cssStack: '"Helvetica Neue", Arial, sans-serif' },
  { id: "georgia", label: "Georgia", family: "Georgia", styleTag: "Editorial Serif", cssStack: 'Georgia, "New York", serif' },
  { id: "baskerville", label: "Baskerville", family: "Baskerville", styleTag: "Classic Serif", cssStack: '"Baskerville", Georgia, serif' },
  { id: "gill-sans", label: "Gill Sans", family: "Gill Sans", styleTag: "Humanist", cssStack: '"Gill Sans", "SF Pro Display", sans-serif' },
  { id: "optima", label: "Optima", family: "Optima", styleTag: "Sculptural", cssStack: '"Optima", "Avenir Next", sans-serif' },
  { id: "menlo", label: "Menlo", family: "Menlo", styleTag: "Code Mono", cssStack: '"Menlo", ui-monospace, monospace' },
];

export interface ColorPalettePreset {
  id: string;
  name: string;
  textColor: string;
  secondaryColor: string;
  accentColor: string;
  backgroundColor: string;
  borderColor: string;
}

export const COLOR_PALETTES: ColorPalettePreset[] = [
  { id: "obsidian-cyan", name: "Obsidian Cyan", textColor: "#F8FAFC", secondaryColor: "#CBD5E1", accentColor: "#7DD3FC", backgroundColor: "#0E1117", borderColor: "#7DD3FC" },
  { id: "aurora-violet", name: "Aurora Violet", textColor: "#FAF5FF", secondaryColor: "#DDD6FE", accentColor: "#C084FC", backgroundColor: "#110D1C", borderColor: "#C084FC" },
  { id: "solar-amber", name: "Solar Amber", textColor: "#FFFBEB", secondaryColor: "#FDE68A", accentColor: "#FBBF24", backgroundColor: "#141008", borderColor: "#FBBF24" },
  { id: "emerald-matrix", name: "Emerald", textColor: "#ECFDF5", secondaryColor: "#A7F3D0", accentColor: "#34D399", backgroundColor: "#07120E", borderColor: "#34D399" },
  { id: "rose-quartz", name: "Rose Quartz", textColor: "#FFF1F2", secondaryColor: "#FECDD3", accentColor: "#FB7185", backgroundColor: "#140B0E", borderColor: "#FB7185" },
  { id: "pure-frost", name: "Pure Frost", textColor: "#FFFFFF", secondaryColor: "#E2E8F0", accentColor: "#FFFFFF", backgroundColor: "#0F172A", borderColor: "#FFFFFF" },
  { id: "midnight-indigo", name: "Midnight", textColor: "#EEF2FF", secondaryColor: "#C7D2FE", accentColor: "#818CF8", backgroundColor: "#0B0E1D", borderColor: "#818CF8" },
  { id: "coral-sunset", name: "Sunset", textColor: "#FFF7ED", secondaryColor: "#FED7AA", accentColor: "#FB923C", backgroundColor: "#160D0A", borderColor: "#FB923C" },
  { id: "arctic-mint", name: "Arctic Mint", textColor: "#F0FDFA", secondaryColor: "#99F6E4", accentColor: "#2DD4BF", backgroundColor: "#081414", borderColor: "#2DD4BF" },
  { id: "light-paper", name: "Light Paper", textColor: "#0F172A", secondaryColor: "#475569", accentColor: "#0284C7", backgroundColor: "#F8FAFC", borderColor: "#0F172A" },
];
