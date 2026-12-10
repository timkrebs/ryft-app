# Screen header

Ryft/Kopf/Tab `96:920`.

| Property or layer | Measured value |
| --- | --- |
| Frame | 353 × 44 pt, transparent, no line, radius 0, no shadow |
| Layout | 0 pt explicit padding, vertically centred. Title fills the available width and truncates with an ellipsis. Trailing action group has an 8 pt gap. |
| Title · 96:921 | Heute · `heading` · `ink` |
| Actions · 96:923 / 96:927 | Each 44 × 44 pt, `panel`, 1 pt solid `line` on all sides, radius 0, contents centred with no explicit padding |
| Quick-log icon · 96:924 | Plus, 15 × 15 pt frame. The dark plus on `panel` is consistent with `ink`. The 6.4% export overscan on the 9.375 pt vector bounds implies a 1.2 pt stroke. |
| Profile · 96:928 | MA · `bodySmall` · `ink` |

<details>
<summary>Raw Figma reference code · 96:920</summary>

```tsx
const assetPathPrefix = "https://www.figma.com/api/mcp/asset/01cdc43a-cf95-43a8-aeb1-10733521d27f";
const imgGroup = `${assetPathPrefix}/a9736.svg`;

export default function RyftKopfTab({ className }: { className?: string }) {
  return (
    <div className={className || "content-stretch flex h-[44px] items-center justify-between relative w-[353px]"} data-node-id="96:920" data-name="Ryft/Kopf/Tab">
      <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Semi_Bold'] font-semibold leading-[1.1] min-w-px not-italic overflow-hidden relative text-[28px] text-[color:var(--base\/ink,#101611)] text-ellipsis tracking-[-0.56px] whitespace-nowrap" data-node-id="96:921">
        Heute
      </p>
      <div className="content-stretch flex gap-[8px] items-start relative shrink-0" data-node-id="96:922" data-name="Aktionen">
        <div className="bg-[var(--base\/panel,#f0f5ef)] border border-[var(--base\/line,#cdd7cd)] border-solid content-stretch flex items-center justify-center relative shrink-0 size-[44px]" data-node-id="96:923" data-name="Schnell-Log">
          <div className="overflow-clip relative shrink-0 size-[15px]" data-node-id="96:924" data-name="icon/plus">
            <div className="absolute inset-[18.75%]" data-node-id="96:925" data-name="Group">
              <div className="absolute inset-[-6.4%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </div>
        <div className="bg-[var(--base\/panel,#f0f5ef)] border border-[var(--base\/line,#cdd7cd)] border-solid content-stretch flex items-center justify-center relative shrink-0 size-[44px]" data-node-id="96:927" data-name="Profil">
          <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[1.45] not-italic relative shrink-0 text-[14px] text-[color:var(--base\/ink,#101611)] whitespace-nowrap" data-node-id="96:928">
            MA
          </p>
        </div>
      </div>
    </div>
  );
}
```

</details>
