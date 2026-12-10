# Brand header

Ryft/Kopf/Marke `96:929`.

| Property or layer | Measured value |
| --- | --- |
| Frame | 353 × 44 pt, transparent, 0 pt padding each side, no line, radius 0, no shadow. Brand and actions at opposite ends, vertically centred. |
| Mark · 96:931 / 105:550 | 26 × 26 pt wrapper, 16 × 20 pt `ink` R at (5, 3) pt. Clear space is 5 pt on both sides and 3 pt above and below. |
| Wordmark · 96:941 | ryft · `wordmark` · `ink`. Gap from wrapper to text 10 pt, from visible R to text 15 pt. |
| Actions · 96:942 | Two centred 44 × 44 pt controls with an 8 pt gap, `panel` fill, 1 pt solid `line` on all sides, radius 0, no explicit padding |
| Quick-log icon · 96:944 | Same plus SVG as Kopf/Tab, in a 15 × 15 pt frame, consistent with `ink` and a 1.2 pt stroke |
| Profile · 96:948 | MA · `bodySmall` · `ink` |

<details>
<summary>Raw Figma reference code · 96:929</summary>

```tsx
const assetPathPrefix = "https://www.figma.com/api/mcp/asset/668f7648-93a1-4671-9fd1-f9b37e5ce880";
const imgRyftR = `${assetPathPrefix}/5e32b.svg`;
const imgGroup = `${assetPathPrefix}/a9736.svg`;

export default function RyftKopfMarke({ className }: { className?: string }) {
  return (
    <div className={className || "content-stretch flex h-[44px] items-center justify-between relative w-[353px]"} data-node-id="96:929" data-name="Ryft/Kopf/Marke">
      <div className="content-stretch flex gap-[10px] items-center relative shrink-0" data-node-id="96:930" data-name="Marke">
        <div className="overflow-clip relative shrink-0 size-[26px]" data-node-id="96:931" data-name="RYFT-Zeichen">
          <div className="absolute h-[20px] left-[5px] top-[3px] w-[16px]" data-node-id="105:550" data-name="Ryft R">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRyftR} />
          </div>
        </div>
        <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-none not-italic relative shrink-0 text-[18px] text-[color:var(--base\/ink,#101611)] tracking-[-1.44px] whitespace-nowrap" data-node-id="96:941">
          ryft
        </p>
      </div>
      <div className="content-stretch flex gap-[8px] items-start relative shrink-0" data-node-id="96:942" data-name="Aktionen">
        <div className="bg-[var(--base\/panel,#f0f5ef)] border border-[var(--base\/line,#cdd7cd)] border-solid content-stretch flex items-center justify-center relative shrink-0 size-[44px]" data-node-id="96:943" data-name="Schnell-Log">
          <div className="overflow-clip relative shrink-0 size-[15px]" data-node-id="96:944" data-name="icon/plus">
            <div className="absolute inset-[18.75%]" data-node-id="96:945" data-name="Group">
              <div className="absolute inset-[-6.4%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </div>
        <div className="bg-[var(--base\/panel,#f0f5ef)] border border-[var(--base\/line,#cdd7cd)] border-solid content-stretch flex items-center justify-center relative shrink-0 size-[44px]" data-node-id="96:947" data-name="Profil">
          <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[1.45] not-italic relative shrink-0 text-[14px] text-[color:var(--base\/ink,#101611)] whitespace-nowrap" data-node-id="96:948">
            MA
          </p>
        </div>
      </div>
    </div>
  );
}
```

</details>
