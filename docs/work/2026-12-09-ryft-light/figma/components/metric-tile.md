# Metric tile

Ryft/Metric Tile `96:766`.

| Property or layer | Measured value |
| --- | --- |
| Frame | 170 × 104 pt, minimum width 170 |
| Padding and gaps | 16 pt each side. Leading aligned column, 10 pt between rows. Value and unit are bottom aligned with a 6 pt gap. |
| Surface | `panel`, no line, radius 0, no shadow |
| Label · 96:767 | Ruhepuls · `utilityCaps` · `muted` |
| Value · 96:769 | 49 · `headingSmall` · `ink` |
| Unit · 96:770 | bpm · `utility` · `muted` |
| Caption · 96:771 | Tiefstwert um 03:40 · `utility` · `muted` |

<details>
<summary>Raw Figma reference code · 96:766</summary>

```tsx
export default function RyftMetricTile({ className }: { className?: string }) {
  return (
    <div className={className || "[word-break:break-word] bg-[var(--base\\/panel,#f0f5ef)] content-stretch flex flex-col gap-[10px] items-start min-w-[170px] not-italic p-[16px] relative whitespace-nowrap"} data-node-id="96:766" data-name="Ryft/Metric Tile">
      <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase" data-node-id="96:767">
        Ruhepuls
      </p>
      <div className="content-stretch flex gap-[6px] items-end relative shrink-0" data-node-id="96:768" data-name="Wert">
        <p className="font-['Inter:Semi_Bold'] font-semibold leading-[1.1] relative shrink-0 text-[24px] text-[color:var(--base\/ink,#101611)] tracking-[-0.48px]" data-node-id="96:769">
          49
        </p>
        <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)]" data-node-id="96:770">
          bpm
        </p>
      </div>
      <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)]" data-node-id="96:771">
        Tiefstwert um 03:40
      </p>
    </div>
  );
}
```

</details>
