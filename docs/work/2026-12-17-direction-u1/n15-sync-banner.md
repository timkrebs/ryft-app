# N15 · Sync banner · Figma reads (2026-12-17, lead)

File `MAChpyOXAIV6loMbRtzZx4`, section `Missing screens` (`226:2126`). Each frame is Today (`116:494`-like, 393 × 852) with
the banner under the title at (14, 164), 365 × 58, between the title (y 116–155) and the Morning briefing card (y 230).

| Variant | Frame | Banner node | Icon tile fill | Icon | Text (Direction/Body/M strong: Inter Semi Bold 14, carbon #151515) | Trailing |
|---|---|---|---|---|---|---|
| Updating | `236:2402` | `236:2545` | Sleep at 14 % (`#7862E9` + `24` alpha) | `Icon/cloud` 20 pt | "Updating", top 21 | `Ring` 16 × 16 at x 333, y 21 (a spinner, Sleep violet arc on hairline) |
| Catching up | `236:2560` | `236:2703` | Sleep at 14 % | `Icon/cloud` | "Catching up 42 %", top **13** | progress: track `hairline #E4E4E8` 289 × 3 at (60, 38), radius 1.5; fill `sleep #7862E9`, width = share × 289 |
| Offline | `236:2717` | `236:2860` | `cloud #F2F2F4` | `Icon/cloud` | "Offline · data from 07:12", top 21 | none |
| Couldn't update | `236:2872` | `236:3015` | Strain at 14 % (`#FF6334` + `24` alpha) | `Icon/info` 20 pt | "Couldn’t update · tap to try again", top 21 | none; the whole banner is the tap target |

Shared geometry: banner fill `pure` (white), corner radius 20, no stroke, no shadow; icon tile 38 × 38 at (10, 10),
radius 12, icon 20 × 20 centred (9, 9); text leading edge x 60, single line.

Prototype: `Couldn't update` → ON_CLICK → `Sync banner` (Updating, `236:2402`). No other banner tap. The rest of Today's
taps are as on `116:494` (avatar → Profile, Morning briefing and Recovery → `133:841`, Sleep → `125:761`, tabs).

Spec (screens.md §0.2, §0.4, §0.5): the banner waits 0.4 s before it appears and stays at least 0.6 s; `banner` motion
(slide and fade 0.25 s); nothing shows when the data is current; "Catching up" only on the first import.
