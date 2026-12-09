# Button

Primär `96:792` · Sekundär `96:798`.

| Property or layer | Measured value |
| --- | --- |
| Frame | Both 353 × 52 pt, radius 0, no shadow |
| Primary surface and padding | `ink`, no line. Top 0, right 6, bottom 0, left 22 pt. Label and arrow box sit at opposite ends, vertically centred. |
| Primary label · 96:793 | Weiter · `button` · `paper` |
| Arrow · 96:794–96:796 | 40 × 40 pt `paper` box, 6 pt clear above and below. Centred 15 × 15 pt glyph frame. The render places a dark arrow on the white box, consistent with `ink`. The vector bounds and export overscan imply a 1.2 pt stroke. |
| Secondary surface and padding | `panel`, 1 pt solid `line` on all sides, 0 pt explicit padding on each side. Single centred label. |
| Secondary label · 96:799 | Nicht jetzt · `body` · `ink` |

<details>
<summary>Raw Figma reference code · 96:792</summary>

```tsx
const assetPathPrefix = "https://www.figma.com/api/mcp/asset/b069bbf2-5f72-4565-919f-69f785a30365";
const imgGroup = `${assetPathPrefix}/1348c.svg`;

export default function RyftButtonPrimar({ className }: { className?: string }) {
  return (
    <div className={className || "bg-[var(--base\\/ink,#101611)] content-stretch flex h-[52px] items-center justify-between pl-[22px] pr-[6px] relative w-[353px]"} data-node-id="96:792" data-name="Ryft/Button/Primär">
      <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-none not-italic relative shrink-0 text-[14px] text-[color:var(--base\/paper,white)] whitespace-nowrap" data-node-id="96:793">
        Weiter
      </p>
      <div className="bg-[var(--base\/paper,white)] content-stretch flex items-center justify-center relative shrink-0 size-[40px]" data-node-id="96:794" data-name="Pfeil">
        <div className="overflow-clip relative shrink-0 size-[15px]" data-node-id="96:795" data-name="icon/arrow">
          <div className="absolute bottom-1/4 left-[18.75%] right-[18.75%] top-1/4" data-node-id="96:796" data-name="Group">
            <div className="absolute inset-[-8%_-6.4%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
```

</details>

<details>
<summary>Raw Figma reference code · 96:798</summary>

```tsx
export default function RyftButtonSekundar({ className }: { className?: string }) {
  return (
    <div className={className || "bg-[var(--base\\/panel,#f0f5ef)] border border-[var(--base\\/line,#cdd7cd)] border-solid content-stretch flex h-[52px] items-center justify-center relative w-[353px]"} data-node-id="96:798" data-name="Ryft/Button/Sekundär">
      <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[1.45] not-italic relative shrink-0 text-[15px] text-[color:var(--base\/ink,#101611)] whitespace-nowrap" data-node-id="96:799">
        Nicht jetzt
      </p>
    </div>
  );
}
```

</details>
