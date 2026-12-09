# Nocturne variables and local styles

The tables cover definitions exposed by sampled frames on Prototyp (Dark) and Hell · App. Node IDs include the earlier design-context reads. `—` marks an unavailable value or field. For new colours returned only as hex, the displayed alpha comes from the final hex byte.

## Variables

### bg/

| Variable | Type | Dark | Hell | Same in both? | Description | Read from |
| --- | --- | --- | --- | --- | --- | --- |
| `bg/background` | COLOR | `#0A0C0B` · α 1 · `#0A0C0BFF` | `#F2F1EC` · α 1 · `#F2F1ECFF` | No | — | Dark `3:30`, `3:176`, `46:833`, `4:1188`, `8:568`<br>Hell `92:483`, `92:1100`, `92:6944`, `92:1846` |
| `bg/dim` | COLOR | `#050606` · α 1 · `#050606FF` | `#B9B8B2` · α 1 · `#B9B8B2FF` | No | — | Dark `4:1188`<br>Hell `92:1846` |
| `bg/raised` | COLOR | `#1C201F` · α 1 · `#1C201FFF` | — | Unknown | — | Dark `3:30`, `4:1188` |
| `bg/surface` | COLOR | — | — | Unknown | — | — |

### text/

| Variable | Type | Dark | Hell | Same in both? | Description | Read from |
| --- | --- | --- | --- | --- | --- | --- |
| `text/inverse` | COLOR | `#0A0C0B` · α 1 · `#0A0C0BFF` | `#F2F1EC` · α 1 · `#F2F1ECFF` | No | — | Dark `3:30`, `3:176`, `46:833`, `4:1188`<br>Hell `92:483`, `92:1100`, `92:6944`, `92:1846` |
| `text/primary` | COLOR | `#F2F1EC` · α 1 · `#F2F1ECFF` | `#0A0C0B` · α 1 · `#0A0C0BFF` | No | — | Dark `3:30`, `3:176`, `46:833`, `4:1188`, `8:568`<br>Hell `92:483`, `92:1100`, `92:6944`, `92:1846` |
| `text/secondary` | COLOR | `#F2F1EC` · α 0.66 · `#F2F1ECA8` | `#0A0C0B` · α 0.66 · `#0A0C0BA8` | No | — | Dark `3:30`, `3:176`, `46:833`, `4:1188`, `8:568`<br>Hell `92:483`, `92:1100`, `92:6944`, `92:1846` |
| `text/tertiary` | COLOR | `#F2F1EC` · α ≈0.5412 · `#F2F1EC8A` | `#0A0C0B` · α 0.62 · `#0A0C0B9E` | No | — | Dark `3:30`, `3:176`, `46:833`, `8:568`<br>Hell `92:483`, `92:6944` |

### line/

| Variable | Type | Dark | Hell | Same in both? | Description | Read from |
| --- | --- | --- | --- | --- | --- | --- |
| `line/ring` | COLOR | `#F2F1EC` · α 0.18 · `#F2F1EC2E` | `#0A0C0B` · α 0.16 · `#0A0C0B29` | No | — | Dark `3:30`, `3:176`, `46:833`, `4:1188`, `8:568`<br>Hell `92:1100`, `92:1846` |
| `line/separator` | COLOR | `#F2F1EC` · α 0.08 · `#F2F1EC14` | `#0A0C0B` · α 0.1 · `#0A0C0B1A` | No | — | Dark `3:30`, `3:176`, `46:833`, `4:1188`, `8:568`<br>Hell `92:483`, `92:1100`, `92:6944`, `92:1846` |

### signal/

| Variable | Type | Dark | Hell | Same in both? | Description | Read from |
| --- | --- | --- | --- | --- | --- | --- |
| `signal/volt` | COLOR | — | `#D8FF4F` · α 1 · `#D8FF4FFF` | Unknown | — | Hell `92:1100` |

### metric/

| Variable | Type | Dark | Hell | Same in both? | Description | Read from |
| --- | --- | --- | --- | --- | --- | --- |
| `metric/recovery` | COLOR | `#63D2B4` · α 1 · `#63D2B4FF` | `#63D2B4` · α 1 · `#63D2B4FF` | Yes | — | Dark `3:176`, `8:568`<br>Hell `92:483` |
| `metric/sleep` | COLOR | `#9B8AF0` · α 1 · `#9B8AF0FF` | `#9B8AF0` · α 1 · `#9B8AF0FF` | Yes | — | Dark `3:176`, `8:568`<br>Hell `92:483` |
| `metric/strain` | COLOR | `#5E8BEA` · α 1 · `#5E8BEAFF` | `#5E8BEA` · α 1 · `#5E8BEAFF` | Yes | — | Dark `3:176`, `8:568`<br>Hell `92:483` |

### muscle/

| Variable | Type | Dark | Hell | Same in both? | Description | Read from |
| --- | --- | --- | --- | --- | --- | --- |
| `muscle/fatigued` | COLOR | `#5E8BEA` · α 1 · `#5E8BEAFF` | `#5E8BEA` · α 1 · `#5E8BEAFF` | Yes | — | Dark `46:833`<br>Hell `92:6944` |
| `muscle/fresh` | COLOR | `#63D2B4` · α 1 · `#63D2B4FF` | `#63D2B4` · α 1 · `#63D2B4FF` | Yes | — | Dark `46:833`<br>Hell `92:6944` |
| `muscle/recovering` | COLOR | `#9B8AF0` · α 1 · `#9B8AF0FF` | `#9B8AF0` · α 1 · `#9B8AF0FF` | Yes | — | Dark `46:833`<br>Hell `92:6944` |

### Other

The sampled frames returned no variables with other prefixes.

## 3 December handover comparison

The handover lists every variable returned by the sampled Figma nodes. It records a single Figma palette, and every observed Dark value matches it at 8-bit precision, including alpha.

Eight observed Hell values differ from that palette. `bg/background` changes from `#0A0C0B` to `#F2F1EC` and `bg/dim` from `#050606` to `#B9B8B2`. `text/primary` and `text/inverse` exchange `#F2F1EC` and `#0A0C0B`. `text/secondary` uses `#0A0C0B` at 66% instead of `#F2F1EC` at 66%. `text/tertiary` changes from `#F2F1EC` at 54% to `#0A0C0B` at 62%. `line/ring` changes from `#F2F1EC` at 18% to `#0A0C0B` at 16%, and `line/separator` from `#F2F1EC` at 8% to `#0A0C0B` at 10%. [3 December Figma handover](../2026-12-03-figma-handover/tokens.md#colours)

## Text styles

Line height and letter spacing are expressed in points and relative units using the returned line-height multipliers and tracking. All returned families, weights, and sizes agree with the 3 December handover.

| Style | Family | Weight | Size | Line height | Letter spacing | Read from |
| --- | --- | --- | --- | --- | --- | --- |
| `Nocturne/body` | Inter | Regular (400) | 15 pt | 21.75 pt · 145% | 0 pt · 0% · 0 em | `92:1100` |
| `Nocturne/button` | Inter | Medium (500) | 15 pt | 18 pt · 120% | 0 pt · 0% · 0 em | `3:30`, `92:1100`, `4:1188`, `92:1846` |
| `Nocturne/callout` | Inter | Regular (400) | 15 pt | 19.5 pt · 130% | 0 pt · 0% · 0 em | `3:30`, `92:483`, `92:1100`, `3:176`, `46:833`, `92:6944`, `4:1188`, `92:1846`, `8:568` |
| `Nocturne/caption` | Inter | Regular (400) | 12 pt | 16.8 pt · 140% | 0 pt · 0% · 0 em | `3:30`, `92:483`, `92:1100`, `3:176`, `46:833`, `92:6944`, `4:1188`, `92:1846`, `8:568` |
| `Nocturne/headline` | Inter | Medium (500) | 17 pt | 22.1 pt · 130% | -0.102 pt · -0.6% · -0.006 em | `92:483`, `3:176`, `4:1188`, `92:1846`, `8:568` |
| `Nocturne/hero` | Inter | Light (300) | 56 pt | 56 pt · 100% | -1.4 pt · -2.5% · -0.025 em | `92:483`, `3:176` |
| `Nocturne/label` | Inter | Regular (400) | 13 pt | 17.55 pt · 135% | 0 pt · 0% · 0 em | `3:30`, `92:483`, `92:1100`, `3:176`, `46:833`, `92:6944`, `4:1188`, `92:1846`, `8:568` |
| `Nocturne/metric` | Inter | Light (300) | 26 pt | 28.6 pt · 110% | -0.39 pt · -1.5% · -0.015 em | `92:483`, `3:176`, `8:568` |
| `Nocturne/micro` | Inter | Regular (400) | 11 pt | 14.3 pt · 130% | 0.11 pt · 1% · 0.01 em | `3:30`, `92:483`, `3:176`, `46:833`, `92:6944`, `8:568` |
| `Nocturne/title` | Inter | Light (300) | 28 pt | 32.48 pt · 116% | -0.42 pt · -1.5% · -0.015 em | `3:30`, `92:1100` |

## Effect styles

| Style inventory | Availability |
| --- | --- |
| Local named effect styles | The sampled design-context responses expose layer effects without local style names. |

The observed layer effects, including the two light card shadows, are recorded in the component specs. [Component specs](komponenten.md#cards)

## Not read

| Variable or style | Unread | Reason |
| --- | --- | --- |
| `bg/surface` | Dark and Hell | No sampled frame returned this variable. |
| `bg/raised` | Hell | Only the Dark Komponenten and Status setzen frames returned this variable. |
| `signal/volt` | Dark | The earlier Hell Mitteilungen design context supplied the Hell value. The sampled Dark frames did not return this variable. |
| `Nocturne/numberLarge` | Current style definition | The sampled frames, including Dark RYFT Age (`8:568`), did not return this style. The 3 December handover records Inter Light 34. |
| Additional variables or text styles and local named effect styles | File-wide inventory | The frame endpoint returns definitions used by its target. The Plugin API inventory read was blocked in the first batch. |

The sample also leaves collection IDs and counts, other collections, variable descriptions and scopes, alias targets, and raw style unit metadata unverified.
