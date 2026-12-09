# Switch

An `96:804` · Aus `96:807`.

| Property or layer | Measured value |
| --- | --- |
| Track | Both 46 × 28 pt. On `ink` with no line. Off `panel` with a 1 pt solid `line` on each side. |
| Padding | 3 pt each side in both exports |
| Thumb · 96:806 / 96:809 | Both 22 × 22 pt, vertically centred. On `paper`, trailing aligned. Off `muted`, leading aligned. |
| Thumb origin (x, y) | On (21, 3) pt. Off (4, 3) pt in the exported border-box layout, including its 1 pt leading border. The off thumb has 3 pt clearance from the outer top and bottom. |
| Corners and effects | Track and thumb radius 0, no shadow |

<details>
<summary>Raw Figma reference code · 96:804</summary>

```tsx
export default function RyftSchalterAn({ className }: { className?: string }) {
  return (
    <div className={className || "bg-[var(--base\\/ink,#101611)] content-stretch flex h-[28px] items-center justify-end p-[3px] relative w-[46px]"} data-node-id="96:804" data-name="Ryft/Schalter/An">
      <div className="bg-[var(--base\/paper,white)] relative shrink-0 size-[22px]" data-node-id="96:806" data-name="Knopf" />
    </div>
  );
}
```

</details>

<details>
<summary>Raw Figma reference code · 96:807</summary>

```tsx
export default function RyftSchalterAus({ className }: { className?: string }) {
  return (
    <div className={className || "bg-[var(--base\\/panel,#f0f5ef)] border border-[var(--base\\/line,#cdd7cd)] border-solid content-stretch flex h-[28px] items-center p-[3px] relative w-[46px]"} data-node-id="96:807" data-name="Ryft/Schalter/Aus">
      <div className="bg-[var(--base\/muted,#505b52)] relative shrink-0 size-[22px]" data-node-id="96:809" data-name="Knopf" />
    </div>
  );
}
```

</details>
