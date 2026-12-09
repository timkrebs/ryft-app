# Topic pill

Ryft/Topic Pill/Recovery `96:773`.

| Property or layer | Measured value |
| --- | --- |
| Frame | 89 × 25 pt, contents vertically centred |
| Padding | Top 6, right 10, bottom 6, left 8 pt |
| Surface | `paper`, 1 pt solid `line` on all sides, radius 0, no shadow |
| Mark · 96:774 | 10 × 10 pt square, `recoveryPrimary`, 8 pt to label |
| Label · 96:775 | Recovery · `micro` · `ink` |

<details>
<summary>Raw Figma reference code · 96:773</summary>

```tsx
export default function RyftTopicPillRecovery({ className }: { className?: string }) {
  return (
    <div className={className || "bg-[var(--base\\/paper,white)] border border-[var(--base\\/line,#cdd7cd)] border-solid content-stretch flex gap-[8px] items-center pl-[8px] pr-[10px] py-[6px] relative"} data-node-id="96:773" data-name="Ryft/Topic Pill/Recovery">
      <div className="bg-[var(--topic\/recovery\/primary,#5cc68b)] relative shrink-0 size-[10px]" data-node-id="96:774" data-name="Marke" />
      <p className="[word-break:break-word] font-['IBM_Plex_Mono:Medium'] leading-[1.1] not-italic relative shrink-0 text-[10px] text-[color:var(--base\/ink,#101611)] tracking-[0.4px] uppercase whitespace-nowrap" data-node-id="96:775">
        Recovery
      </p>
    </div>
  );
}
```

</details>
