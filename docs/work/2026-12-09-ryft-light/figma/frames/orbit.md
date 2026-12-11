# t1 · Heute · Orbit

Ryft Redesign (Light) → Today → t1 Heute `97:484` → Orbit `97:490`.

| Property or layer | Measured value |
| --- | --- |
| Orbit block · `97:490` | 353 × 236 pt. The 236 × 236 pt gauge (`97:491`) sits at (58.5, 0), with equal space on both sides. |
| Ring geometry · `97:492` | Three concentric rings centred at (118, 118) in the gauge. Diameters below run through the middle of the stroke. Each coloured arc starts at 12 o’clock and runs clockwise to a solid endpoint dot. |
| Outer ring · strain | Ø216 pt (radius 108). The coloured arc covers about 40% of the circle. Arc and dot match `topic/strain/primary` (`#EDAC65`). |
| Middle ring · recovery | Ø168 pt (radius 84). The coloured arc covers about 72%. Arc and dot match `topic/recovery/primary` (`#5CC68B`). |
| Inner ring · sleep | Ø120 pt (radius 60). The coloured arc covers about 84%. Arc and dot match `topic/sleep/primary` (`#B0CDF0`). |
| Strokes and dots | All three tracks are 2 pt wide and match `base/line` (`#CDD7CD`). All three coloured arcs have 4 pt strokes with rounded starts. Each has one Ø12 pt endpoint dot. |
| Ticks and halo | 0 ticks on each ring, so tick length is inapplicable. No visible halo around the rings or dots. The SVG’s internal opacity settings are unreported. |
| Centre stack · `97:502` | 84 × 62 pt at (80.5, 80) relative to the gauge. Both text layers are horizontally centred in the stack. The gap between their layout boxes is 2 pt. |
| Centre value · `97:503` | 56 × 47 pt. `Ryft/Hero 48` uses Inter Medium (500), 48 pt, 98% leading and −3% tracking (−1.44 pt). |
| Centre label · `97:504` | 84 × 13 pt. `Ryft/Utility Caps 11` uses IBM Plex Mono Regular (400), 11 pt, 120% leading and +4% tracking (+0.44 pt), rendered uppercase. |

Call 39 returned the rings as one SVG. Ring geometry was measured on the 1× screenshot. Ring colours were identified by matching solid pixels to the [Light variable values](../variables.md). The design context exposes the text colour bindings directly. Text box dimensions come from the [t1 frame metadata](../components/section-header-card.md).

Call 40 (`get_screenshot`, `97:490`) produced [orbit.png](orbit.png) from inline PNG bytes at 353 × 236 px.

## Text layers

| Node ID | Text | Ryft text style | Colour variable |
| --- | --- | --- | --- |
| `97:503` | 72 | `Ryft/Hero 48` | `base/ink` (`#101611`) |
| `97:504` | Bereitschaft (rendered BEREITSCHAFT) | `Ryft/Utility Caps 11` | `base/muted` (`#505B52`) |

<details>
<summary>Raw Figma reference code · 97:490</summary>

```tsx
const assetPathPrefix = "https://www.figma.com/api/mcp/asset/ea429f16-1731-48ee-b3c7-6d35c7353965";
const imgOrbit = `${assetPathPrefix}/c429301f264a4b05.svg`;

export default function Orbit() {
  return (
    <div className="content-stretch flex items-start justify-center relative size-full" data-node-id="97:490" data-name="Orbit">
      <div className="relative shrink-0 size-[236px]" data-node-id="97:491" data-name="Orbit-Anzeige">
        <div className="absolute left-0 size-[236px] top-0" data-node-id="97:492" data-name="Orbit">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgOrbit} />
        </div>
        <div className="[word-break:break-word] absolute content-stretch flex flex-col gap-[2px] items-center left-[80.5px] not-italic top-[80px] whitespace-nowrap" data-node-id="97:502" data-name="Mitte">
          <p className="font-['Inter:Medium'] font-medium leading-[0.98] relative shrink-0 text-[48px] text-[color:var(--base\/ink,#101611)] tracking-[-1.44px]" data-node-id="97:503">
            72
          </p>
          <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase" data-node-id="97:504">
            Bereitschaft
          </p>
        </div>
      </div>
    </div>
  );
}
```

</details>
