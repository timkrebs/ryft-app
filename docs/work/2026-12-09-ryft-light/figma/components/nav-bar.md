# Docked navigation bar

Ryft/Tabs/Heute `96:810`.

| Property or layer | Measured value |
| --- | --- |
| Bar | 393 × 64 pt, `paper`. Top edge only, 1 pt solid `line`. Radius 0, no shadow. |
| Layout | 0 pt explicit padding, five equal flexible columns (78.6 pt each at 393 pt), 0 pt between columns. Each icon and label form a centred vertical stack with a 5 pt gap. |
| Icons · 96:812 / 817 / 821 / 825 / 829 | Each SVG occupies a 20 × 20 pt frame. The page export confirms the active icon uses `paper` and inactive icons use `muted`. The assets depict a target, moon, dumbbell, utensils and bars, in tab order. |
| Active column and label · 96:811 / 96:815 | Heute · `micro` · `paper` on `ink` |
| Inactive labels · 96:819 / 823 / 827 / 831 | Schlaf, Fitness, Ernährung, Insights · all `micro` · `muted` on the bar’s `paper` |

<details>
<summary>Raw Figma reference code · 96:810</summary>

```tsx
const assetPathPrefix = "https://www.figma.com/api/mcp/asset/58d49cc5-f362-458b-9fd9-f2348efcfd64";
const imgIcon = `${assetPathPrefix}/80fe3.svg`;
const imgIcon1 = `${assetPathPrefix}/6983b.svg`;
const imgIcon2 = `${assetPathPrefix}/a91e0.svg`;
const imgIcon3 = `${assetPathPrefix}/6e0ff.svg`;
const imgIcon4 = `${assetPathPrefix}/90016.svg`;

export default function RyftTabsHeute({ className }: { className?: string }) {
  return (
    <div className={className || "bg-[var(--base\\/paper,white)] border-[var(--base\\/line,#cdd7cd)] border-solid border-t content-stretch flex h-[64px] items-center justify-between relative w-[393px]"} data-node-id="96:810" data-name="Ryft/Tabs/Heute">
      <div className="bg-[var(--base\/ink,#101611)] content-stretch flex flex-[1_0_0] flex-col gap-[5px] h-full items-center justify-center min-w-px relative" data-node-id="96:811" data-name="Tab · Heute">
        <div className="relative shrink-0 size-[20px]" data-node-id="96:812" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon} />
        </div>
        <p className="[word-break:break-word] font-['IBM_Plex_Mono:Medium'] leading-[1.1] not-italic relative shrink-0 text-[10px] text-[color:var(--base\/paper,white)] tracking-[0.4px] uppercase whitespace-nowrap" data-node-id="96:815">
          Heute
        </p>
      </div>
      <div className="content-stretch flex flex-[1_0_0] flex-col gap-[5px] h-full items-center justify-center min-w-px relative" data-node-id="96:816" data-name="Tab · Schlaf">
        <div className="relative shrink-0 size-[20px]" data-node-id="96:817" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon1} />
        </div>
        <p className="[word-break:break-word] font-['IBM_Plex_Mono:Medium'] leading-[1.1] not-italic relative shrink-0 text-[10px] text-[color:var(--base\/muted,#505b52)] tracking-[0.4px] uppercase whitespace-nowrap" data-node-id="96:819">
          Schlaf
        </p>
      </div>
      <div className="content-stretch flex flex-[1_0_0] flex-col gap-[5px] h-full items-center justify-center min-w-px relative" data-node-id="96:820" data-name="Tab · Fitness">
        <div className="relative shrink-0 size-[20px]" data-node-id="96:821" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon2} />
        </div>
        <p className="[word-break:break-word] font-['IBM_Plex_Mono:Medium'] leading-[1.1] not-italic relative shrink-0 text-[10px] text-[color:var(--base\/muted,#505b52)] tracking-[0.4px] uppercase whitespace-nowrap" data-node-id="96:823">
          Fitness
        </p>
      </div>
      <div className="content-stretch flex flex-[1_0_0] flex-col gap-[5px] h-full items-center justify-center min-w-px relative" data-node-id="96:824" data-name="Tab · Ernährung">
        <div className="relative shrink-0 size-[20px]" data-node-id="96:825" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon3} />
        </div>
        <p className="[word-break:break-word] font-['IBM_Plex_Mono:Medium'] leading-[1.1] not-italic relative shrink-0 text-[10px] text-[color:var(--base\/muted,#505b52)] tracking-[0.4px] uppercase whitespace-nowrap" data-node-id="96:827">
          Ernährung
        </p>
      </div>
      <div className="content-stretch flex flex-[1_0_0] flex-col gap-[5px] h-full items-center justify-center min-w-px relative" data-node-id="96:828" data-name="Tab · Insights">
        <div className="relative shrink-0 size-[20px]" data-node-id="96:829" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon4} />
        </div>
        <p className="[word-break:break-word] font-['IBM_Plex_Mono:Medium'] leading-[1.1] not-italic relative shrink-0 text-[10px] text-[color:var(--base\/muted,#505b52)] tracking-[0.4px] uppercase whitespace-nowrap" data-node-id="96:831">
          Insights
        </p>
      </div>
    </div>
  );
}
```

</details>
