# Pixel R and wordmark

Lockup `96:679` · standalone 16 × 20 R `105:517`.

| Property or layer | Measured value |
| --- | --- |
| Lockup | 52 × 20 pt, horizontally arranged, vertically centred, 8 pt gap. Transparent, padding 0 each side, no line, radius 0, no shadow. |
| Mark · 105:528 / 105:517 | 16 × 20 pt, four columns by five rows. Cells 4 × 4 pt on a 4 pt pitch, 0 pt gap. Filled cells `ink`, remaining cells transparent. |
| Wordmark · 96:693 | ryft · `wordmark` · `ink` |
| Occupied cells (column, row) | (0,0) (1,0) (2,0) / (3,1) / (1,2) (2,2) / (0,3) (2,3) / (0,4) (3,4) |
| Website vector | `plattform/web/src/views/atlas/Art.tsx`, functions `pixels` and `Mark`, read from local `origin/main` at `3a1359dd`. SVG viewBox `0 0 4 5`, 1 × 1 unit cells on integer coordinates, 0 gap and `currentColor` fill. |
| Website path construction | Each occupied cell emits `M{x} {y}h1v1h-1z`. The top-left cell is (0,0). At 16 × 20 pt each SVG unit is 4 pt. |

The reference code exposes the mark as an SVG image. Sampling the cell centres in the exported Figma page confirms the following row masks at both the small and large sizes — `1110 0001 0110 1010 1001`. The local platform checkout has an older orbit logo. The pixel vector is present in the platform repository’s `origin/main` revision above.

<details>
<summary>Raw Figma reference code · 96:679</summary>

```tsx
const assetPathPrefix = "https://www.figma.com/api/mcp/asset/76b4c8db-eb4a-43e5-9738-692d48258729";
const imgRyftR = `${assetPathPrefix}/f6b2e.svg`;

export default function Lockup() {
  return (
    <div className="content-stretch flex gap-[8px] items-center relative size-full" data-node-id="96:679" data-name="Lockup">
      <div className="h-[20px] relative shrink-0 w-[16px]" data-node-id="105:528" data-name="Ryft R">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRyftR} />
      </div>
      <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-none not-italic relative shrink-0 text-[18px] text-[color:var(--base\/ink,#101611)] tracking-[-1.44px] whitespace-nowrap" data-node-id="96:693">
        ryft
      </p>
    </div>
  );
}
```

</details>

<details>
<summary>Raw Figma reference code · 105:517</summary>

```tsx
const assetPathPrefix = "https://www.figma.com/api/mcp/asset/cc42c192-72db-470a-b20a-68484704ec4a";
const imgRyftR = `${assetPathPrefix}/f6b2e.svg`;

export default function RyftR() {
  return (
    <div className="relative size-full" data-node-id="105:517" data-name="Ryft R">
      <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRyftR} />
    </div>
  );
}
```

</details>
