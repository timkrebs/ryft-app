# Komponenten

The **Prototyp** board is node **3:30**, 1900 × 382 pt. Its 14 named components are organized below by name prefix. The board uses **bg/background** at **#0A0C0B**, radius 24, and wrapping layout with 40 pt padding and gap. **Hell · App** contains no Komponenten board. Its examples here are from **t1 · Heute** (92:483) and **o8 · Mitteilungen** (92:1100).

The board metadata and design contexts provide dimensions, exported paints and effects, and visible typography. The switch colours below are sampled from Figma’s renders. The Plugin API read was blocked, so underlying SVG layer bindings and native effect/style IDs remain unverified. Dimensions are in pt. [Dark reference PNG](komponenten-dark.png)

## Tabs/*

| Active tab | Prototyp component |
| --- | --- |
| Heute | 3:47 |
| Schlaf | 3:63 |
| Fitness | 3:79 |
| Ernährung | 3:95 |
| Insights | 3:111 |

| Property | Dark | Hell · App / t1 (92:641) |
| --- | --- | --- |
| Floating bar | 361 × 62, radius 31. Horizontal padding 6, vertical padding 8. Five equal-width, centered tabs. | Same geometry. The instance sits 16 pt from the left and bottom screen edges. |
| Bar fill | Raw **#F2F1EC**, α 0.08, with background blur 15. | Raw **#FFFFFF**, opaque. The export shows a solid fill. |
| Bar stroke | 1 pt raw white, α 0.30 in the export. | The export exposes no separate stroke. |
| Bar shadows | CSS drop shadow **#000000**, α 0.40, offset (0, 10), blur parameter 14. | Two CSS drop shadows **#0A0D0A**. α 0.12, offset (0, 12), blur parameter 14, followed by α 0.06, offset (0, 2), blur parameter 2. |
| Each tab | 46 high, radius 23. Vertical icon-to-label gap 3. | Same. |
| Active pill and content | Fill **text/primary** = **#F2F1EC**. Label **text/inverse** = **#0A0C0B**. The glyph renders dark. | Fill **text/primary** = **#0A0C0B**. Label **text/inverse** = **#F2F1EC**. The glyph renders light. |
| Inactive tabs | No tab fill. Labels are exported as **text/secondary**, with **#FFFFFF** as the CSS fallback on this board. | No tab fill. **text/secondary** = **#0A0C0B**, α 0.66. |
| Icon and label | Icon box 20 × 20. **Nocturne/micro**, Inter Regular 11, 130% line height, +0.11 pt tracking (+1%). | Same. |

The tab icons came through as SVG assets. The export does not expose their source-layer variable bindings or the native spreads of the bar shadows.

## Button/*

| Variant | Size and layout | Dark | Hell |
| --- | --- | --- | --- |
| **Button/Primär** (3:31) | 353 × 52, radius 26, padding 22 left and 6 right, horizontal space-between. The arrow sits inside a 40 × 40 circle, radius 20. Icon box 15 × 15. | Background **text/primary** = **#F2F1EC**, label **text/inverse** = **#0A0C0B**, arrow circle **bg/background** = **#0A0C0B**. **Nocturne/button**, Inter Medium 15, 120%. | Light instance 92:1154 keeps the geometry. Background **text/primary** = **#0A0C0B**, label **text/inverse** = **#F2F1EC**, arrow circle **bg/background** = **#F2F1EC**. |
| **Button/Sekundär** (3:37) | 353 × 52, radius 26, centered. Exported without fill or shadow. | 1 pt **line/ring** = **#F2F1EC**, α 0.18. Label **text/primary** = **#F2F1EC**. **Nocturne/callout**, Inter Regular 15, 130%. | The Hell values of the matching tokens are **line/ring** = **#0A0C0B**, α 0.16, and **text/primary** = **#0A0C0B**. A light instance of this exact secondary button was not inspected. |

## Chip/*

Both components are 36 high with radius 18, 16 pt horizontal padding, centered content, and **Nocturne/label** (Inter Regular 13, 135% line height, zero tracking).

| Variant | Board size | Dark | Hell values of the same tokens |
| --- | --- | --- | --- |
| **Chip/Standard** (3:39) | 86 × 36 | Unfilled, 1 pt **line/ring** = **#F2F1EC**, α 0.18. Label **text/primary** = **#F2F1EC**. | Ring **#0A0C0B**, α 0.16. Label **#0A0C0B**. |
| **Chip/Ausgewählt** (3:41) | 84 × 36 | Fill **text/primary** = **#F2F1EC**. Label **text/inverse** = **#0A0C0B**. | Fill **#0A0C0B**. Label **#F2F1EC**. |

The Hell column gives the token values observed in other light layers. The sampled light screens did not expose a matching chip instance.

## Schalter/*

Both switches are **46 × 28**. Their renders show a pill track (radius 14) and a 22 × 22 circular thumb with 3 pt edge inset. The thumb moves to the trailing edge when on. Each design-context export flattened the whole switch to an SVG, so the exact swatch bindings and native effects are unavailable.

| Variant | Dark board render | Hell notifications render |
| --- | --- | --- |
| **Schalter/An** (3:43; light 92:1133) | Track **#F2F1EC**, thumb **#0A0C0B**. | Track **#0A0C0B**, thumb **#F2F1EC**. |
| **Schalter/Aus** (3:45; light 92:1152) | Track **#1C201F**, composited thumb **#AAAAA7**, composited 1 px rim **#434543**. | Track **#E7E6E0**, composited thumb **#565653**, composited 1 px rim **#C4C3BE**. |

The rendered on-state track and thumb match the respective **text/primary** and **text/inverse** values.

## Kopf/* and round icon buttons

| Variant | Geometry | Typography and colour |
| --- | --- | --- |
| **Kopf/Tab** (3:127) | 353 × 44, horizontal space-between, action group gap 8. | Title **Nocturne/title**, Inter Light 28, 116% line height, −0.42 pt tracking. **text/primary**. |
| **Kopf/Marke** (3:136; light 92:487) | 353 × 44, horizontal space-between, action group gap 8. Wordmark group has a 26 × 26 RYFT mark and gap 10. | Wordmark Inter Regular 15 (callout metrics), 130% line height, 4.8 pt tracking. **text/primary**. |

**Schnell-Log** and **Profil** each measure **44 × 44**, radius **22**, with centered contents. Schnell-Log uses a 15 × 15 plus icon. Profil uses a **Nocturne/label** monogram in **text/primary**. The dark board exports a 1 pt **line/ring** stroke (**#F2F1EC**, α 0.18) over a transparent circle. The light header at 92:487 exports raw **#FFFFFF** fill and no stroke, with the monogram in **#0A0C0B**. The light **Zurück** button (92:1105) uses the same white 44 × 44 circle with a 15 × 15 icon. The 40 pt circle in the primary button is its inner arrow affordance.

## Cards

The light grouped card **Karte** (92:1124) is 353 × 176, radius 22, clipped, filled with raw **#FFFFFF** at α 1. No outer stroke appears in the export, and the screenshot’s straight edge transitions directly to the white fill. Internal row separators use a 1 pt **line/separator** stroke (**#0A0C0B**, α 0.10). The stacked rows have minimum height 52, 16 pt horizontal padding, 10 pt vertical padding, a 12 pt content gap, and a 2 pt gap between titles and captions. Text uses **Nocturne/callout** in **text/primary** and **Nocturne/caption** in **text/secondary**.

| Light grouped-card shadow | Colour | Alpha | X | Y | Blur | Spread |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Drop shadow 1 | **#0A0D0A** | 0.05 | 0 | 10 | 24 | 0 |
| Drop shadow 2 | **#0A0D0A** | 0.04 | 0 | 1 | 2 | 0 |

The light **Brief** card (92:522) also uses opaque **#FFFFFF**, radius 22, 353 pt width, 16 pt padding, 4 pt gap, and no outer stroke in the export. Its CSS filter uses the same shadow colours, alphas and offsets as the grouped card, with drop-shadow blur parameters 12 and 1. The named native effect style was unavailable. The title uses **Nocturne/headline** and the **Warum** action uses **Nocturne/label**.

Cards sit outside the dark Komponenten board. The prior Dark handover documented a 22 pt radius, warm white **#F2F1EC** at α 0.06, background blur 26, and a 1 pt gradient rim with white at α 0.30, 0.04, and 0.09 plus an inner top highlight. These values come from the earlier handover. [Dark glass card reference](../2026-12-03-figma-handover/tokens.md#glass-decided-2026-12-03-it-goes-into-the-app)

## Colour tiles

These three light tiles sit together on **t1 · Heute**. Each is **112 × 92**, radius **22**, with **12 pt** horizontal and top padding, **10 pt** bottom padding, and vertical space-between. The row is 353 pt wide with space-between, yielding 8.5 pt gaps. Titles use **Nocturne/caption**, values **Nocturne/metric**, and small secondary readings **Nocturne/micro**. Foreground **text/primary** resolves to **#0A0C0B**.

| Tile | Light node | Base fill |
| --- | --- | --- |
| Kachel · Erholung | 92:506 | **metric/recovery** = **#63D2B4** |
| Kachel · Schlaf | 92:511 | **metric/sleep** = **#9B8AF0** |
| Kachel · Belastung | 92:516 | **metric/strain** = **#5E8BEA** |

The base token is topped by a raw white elliptical radial fade. The exported render places its center at **(56, 46)** with horizontal and vertical radii of about **62.71** and **55.22**. Its SVG uses radius 10 with transform **matrix(6.271 0 0 5.5222 56 46)**.

| Stop | Overlay |
| --- | --- |
| 0% | **#FFFFFF**, α 0.6596 |
| 40% | **#FFFFFF**, α 0.612 |
| 75% | **#FFFFFF**, α 0.34 |
| 100% | **#FFFFFF**, α 0.0544 |

The sampled light tile layers expose no stroke or shadow. The Dark glow tile’s current paint stack was unavailable in the sampled design contexts. The earlier handover documents a gradient rim at 45% on Dark colour tiles. [Dark tile reference](../2026-12-03-figma-handover/tokens.md#glass-decided-2026-12-03-it-goes-into-the-app)

## Volt outline in Hell

Onboarding’s active **Schritt** marker in **o8 · Mitteilungen** (92:1116) is **18 × 3**, radius **2**, with **signal/volt** fill **#D8FF4F** and a solid **1 pt #0A0C0B** outline. The outline is emitted as a raw colour. Completed markers use **text/primary** and the upcoming marker uses **line/ring**, α 0.16.

## Zeile/Lebensmittel

The board row (3:156) is **353 × 98**, with horizontal padding **16**, vertical padding **14**, a vertical gap of **8**, and a 1 pt top stroke in **line/separator**. Its 321 pt inner row has space-between. The pencil icon is **14 × 14** with gap **8** after the amount. The product and amount use **Nocturne/callout** in **text/primary**. The footnote and status use **Nocturne/caption** in **text/secondary**. The estimated-status mark is **8 × 8** with a gap of **6** before its label.

Dark uses **#F2F1EC** for all three tokens with α **0.08** for the separator and **0.66** for secondary text. The same Hell tokens are **#0A0C0B**, with α **0.10** and **0.66**, respectively. The sampled light design contexts did not expose this exact row instance.
