# Score tile

Erholung `96:746` · Belastung `96:756`.

| Property or layer | Measured value |
| --- | --- |
| Frame | 140 × 106 pt each, minimum width 140 |
| Padding | 16 pt on all four sides |
| Layout | Leading aligned column, 20 pt between label and value row. Value and unit align at the bottom, 6 pt apart. |
| Surface | Erholung `recoveryTint`, Belastung `strainTint`. Both have a 1 pt solid `line` on all sides, radius 0 and no shadow. |
| Label · 96:747 / 96:757 | Erholung / Belastung · `utilityCaps` |
| Value · 96:749 / 96:759 | 72 / 8,4 · `heroSmall` |
| Unit · 96:750 / 96:760 | % / von 21 · `utility` |
| Text colour, all three layers | Erholung `forest`, Belastung `ink` |

<details>
<summary>Raw Figma reference code · 96:746</summary>

```tsx
export default function RyftScoreCardErholung({ className }: { className?: string }) {
  return (
    <div className={className || "[word-break:break-word] bg-[var(--topic\\/recovery\\/tint,#bdf2c5)] border border-[var(--base\\/line,#cdd7cd)] border-solid content-stretch flex flex-col gap-[20px] items-start min-w-[140px] not-italic p-[16px] relative text-[color:var(--base\\/forest,#154e42)] whitespace-nowrap"} data-node-id="96:746" data-name="Ryft/Score Card/Erholung">
      <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] tracking-[0.44px] uppercase" data-node-id="96:747">
        Erholung
      </p>
      <div className="content-stretch flex gap-[6px] items-end relative shrink-0" data-node-id="96:748" data-name="Wert">
        <p className="font-['Inter:Medium'] font-medium leading-[0.98] relative shrink-0 text-[40px] tracking-[-1.2px]" data-node-id="96:749">
          72
        </p>
        <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px]" data-node-id="96:750">
          %
        </p>
      </div>
    </div>
  );
}
```

</details>

<details>
<summary>Raw Figma reference code · 96:756</summary>

```tsx
export default function RyftScoreCardBelastung({ className }: { className?: string }) {
  return (
    <div className={className || "[word-break:break-word] bg-[var(--topic\\/strain\\/tint,#ffddb0)] border border-[var(--base\\/line,#cdd7cd)] border-solid content-stretch flex flex-col gap-[20px] items-start min-w-[140px] not-italic p-[16px] relative text-[color:var(--base\\/ink,#101611)] whitespace-nowrap"} data-node-id="96:756" data-name="Ryft/Score Card/Belastung">
      <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] tracking-[0.44px] uppercase" data-node-id="96:757">
        Belastung
      </p>
      <div className="content-stretch flex gap-[6px] items-end relative shrink-0" data-node-id="96:758" data-name="Wert">
        <p className="font-['Inter:Medium'] font-medium leading-[0.98] relative shrink-0 text-[40px] tracking-[-1.2px]" data-node-id="96:759">
          8,4
        </p>
        <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px]" data-node-id="96:760">
          von 21
        </p>
      </div>
    </div>
  );
}
```

</details>
