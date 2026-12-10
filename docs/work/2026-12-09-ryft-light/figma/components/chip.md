# Chip

Standard `96:800` · Ausgewählt `96:802`.

| Property or layer | Measured value |
| --- | --- |
| Frame | Standard 90 × 36 pt, selected 88 × 36 pt, width fits content |
| Padding | Top 0, right 16, bottom 0, left 16 pt. One centred label. |
| Standard | `panel`, 1 pt solid `line` on each side |
| Selected | `ink`, no line |
| Labels · 96:801 / 96:803 | Auswahl · `bodySmall`. Standard `ink`, selected `paper`. |
| Corners and effects | Radius 0, no shadow |

<details>
<summary>Raw Figma reference code · 96:800</summary>

```tsx
export default function RyftChipStandard({ className }: { className?: string }) {
  return (
    <div className={className || "bg-[var(--base\\/panel,#f0f5ef)] border border-[var(--base\\/line,#cdd7cd)] border-solid content-stretch flex h-[36px] items-center justify-center px-[16px] relative"} data-node-id="96:800" data-name="Ryft/Chip/Standard">
      <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[1.45] not-italic relative shrink-0 text-[14px] text-[color:var(--base\/ink,#101611)] whitespace-nowrap" data-node-id="96:801">
        Auswahl
      </p>
    </div>
  );
}
```

</details>

<details>
<summary>Raw Figma reference code · 96:802</summary>

```tsx
export default function RyftChipAusgewahlt({ className }: { className?: string }) {
  return (
    <div className={className || "bg-[var(--base\\/ink,#101611)] content-stretch flex h-[36px] items-center justify-center px-[16px] relative"} data-node-id="96:802" data-name="Ryft/Chip/Ausgewählt">
      <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[1.45] not-italic relative shrink-0 text-[14px] text-[color:var(--base\/paper,white)] whitespace-nowrap" data-node-id="96:803">
        Auswahl
      </p>
    </div>
  );
}
```

</details>
