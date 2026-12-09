# Ryft text styles

The 12 specimens in the Type section match the named styles in the frame definitions. Figma returned bare numbers for line height and letter spacing. Their units, text case and variable bindings are unreported. [Type](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=96-584)

| Text style | Font family | Font style | Weight | Size | Line height (unit unreported) | Letter spacing (unit unreported) | Text case |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Ryft/Hero 48 | Inter | Medium | 500 | 48 | 0.9800000190734863 | -3 | Unreported |
| Ryft/Hero 40 | Inter | Medium | 500 | 40 | 0.9800000190734863 | -3 | Unreported |
| Ryft/Heading 28 | Inter | Semi Bold | 600 | 28 | 1.100000023841858 | -2 | Unreported |
| Ryft/Heading 24 | Inter | Semi Bold | 600 | 24 | 1.100000023841858 | -2 | Unreported |
| Ryft/Card Title 18 | Inter | Medium | 500 | 18 | 1.2000000476837158 | -1 | Unreported |
| Ryft/Wordmark 18 | Inter | Semi Bold | 600 | 18 | 1 | -8 | Unreported |
| Ryft/Body 15 | Inter | Regular | 400 | 15 | 1.4500000476837158 | 0 | Unreported |
| Ryft/Body Small 14 | Inter | Regular | 400 | 14 | 1.4500000476837158 | 0 | Unreported |
| Ryft/Button 14 | Inter | Medium | 500 | 14 | 1 | 0 | Unreported |
| Ryft/Utility 11 | IBM Plex Mono | Regular | 400 | 11 | 1.2000000476837158 | 0 | Unreported |
| Ryft/Utility Caps 11 | IBM Plex Mono | Regular | 400 | 11 | 1.2000000476837158 | 4 | Unreported |
| Ryft/Micro 10 | IBM Plex Mono | Medium | 500 | 10 | 1.100000023841858 | 4 | Unreported |

## Raw Figma output

`get_variable_defs` returned this payload for frame `96:514`.

```json
{"base/ink":"#101611","Ryft/Hero 40":"Font(family: \"Inter\", style: Medium, size: 40, weight: 500, lineHeight: 0.9800000190734863, letterSpacing: -3)","Ryft/Heading 28":"Font(family: \"Inter\", style: Semi Bold, size: 28, weight: 600, lineHeight: 1.100000023841858, letterSpacing: -2)","base/muted":"#505b52","Ryft/Utility 11":"Font(family: \"IBM Plex Mono\", style: Regular, size: 11, weight: 400, lineHeight: 1.2000000476837158, letterSpacing: 0)","base/paper":"#ffffff","base/line":"#cdd7cd","Ryft/Utility Caps 11":"Font(family: \"IBM Plex Mono\", style: Regular, size: 11, weight: 400, lineHeight: 1.2000000476837158, letterSpacing: 4)","base/panel":"#f0f5ef","base/forest":"#154e42","topic/sleep/primary":"#b0cdf0","topic/sleep/tint":"#c6e4ff","topic/recovery/primary":"#5cc68b","topic/recovery/tint":"#bdf2c5","topic/strain/primary":"#edac65","topic/strain/tint":"#ffddb0","topic/workouts/primary":"#b99bea","topic/workouts/tint":"#e5d5ff","topic/nutrition/primary":"#e097bc","topic/nutrition/tint":"#ffdaea","Ryft/Hero 48":"Font(family: \"Inter\", style: Medium, size: 48, weight: 500, lineHeight: 0.9800000190734863, letterSpacing: -3)","Ryft/Heading 24":"Font(family: \"Inter\", style: Semi Bold, size: 24, weight: 600, lineHeight: 1.100000023841858, letterSpacing: -2)","Ryft/Card Title 18":"Font(family: \"Inter\", style: Medium, size: 18, weight: 500, lineHeight: 1.2000000476837158, letterSpacing: -1)","Ryft/Wordmark 18":"Font(family: \"Inter\", style: Semi Bold, size: 18, weight: 600, lineHeight: 1, letterSpacing: -8)","Ryft/Body 15":"Font(family: \"Inter\", style: Regular, size: 15, weight: 400, lineHeight: 1.4500000476837158, letterSpacing: 0)","Ryft/Body Small 14":"Font(family: \"Inter\", style: Regular, size: 14, weight: 400, lineHeight: 1.4500000476837158, letterSpacing: 0)","Ryft/Button 14":"Font(family: \"Inter\", style: Medium, size: 14, weight: 500, lineHeight: 1, letterSpacing: 0)","Ryft/Micro 10":"Font(family: \"IBM Plex Mono\", style: Medium, size: 10, weight: 500, lineHeight: 1.100000023841858, letterSpacing: 4)"}
```

## Units from design context (call 8)

Figma’s code sets line height as a unitless multiple of font size. For example, `leading-[0.98]` means 98% and `leading-none` means 100%. The code emits nonzero letter spacing in pixels. Comparing those values with the style definitions above shows that the style’s letter-spacing number is a percentage of font size. At −3%, Hero 48 has −1.44 px of spacing and Hero 40 has −1.2 px.

The table describes each specimen, including properties inherited from its row. The repeated uppercase labels beside the specimens have their own styling. “Omitted” means the code emits no tracking class for that specimen and its style definition reports zero.

| Style | Font size (px) | Line height in code | Letter spacing in code | Text transform |
| --- | ---: | --- | --- | --- |
| Ryft/Hero 48 | 48 | `leading-[0.98]` | `tracking-[-1.44px]` | None |
| Ryft/Hero 40 | 40 | `leading-[0.98]` | `tracking-[-1.2px]` | None |
| Ryft/Heading 28 | 28 | `leading-[1.1]` | `tracking-[-0.56px]` | None |
| Ryft/Heading 24 | 24 | `leading-[1.1]` | `tracking-[-0.48px]` | None |
| Ryft/Card Title 18 | 18 | `leading-[1.2]` | `tracking-[-0.18px]` | None |
| Ryft/Wordmark 18 | 18 | `leading-none` | `tracking-[-1.44px]` | None |
| Ryft/Body 15 | 15 | `leading-[1.45]` | Omitted | None |
| Ryft/Body Small 14 | 14 | `leading-[1.45]` | Omitted | None |
| Ryft/Button 14 | 14 | `leading-none` | Omitted | None |
| Ryft/Utility 11 | 11 | `leading-[1.2]` | Omitted | None |
| Ryft/Utility Caps 11 | 11 | `leading-[1.2]` | `tracking-[0.44px]` | `uppercase` |
| Ryft/Micro 10 | 10 | `leading-[1.1]` | `tracking-[0.4px]` | `uppercase` |

Raw lines from the Type section response follow.

```text
      <p className="font-['Inter:Semi_Bold'] font-semibold leading-[1.1] relative shrink-0 text-[28px] text-[color:var(--base\/ink,#101611)] tracking-[-0.56px] whitespace-nowrap" data-node-id="96:585">
      <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] whitespace-nowrap" data-node-id="96:586">
        <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase w-[180px]" data-node-id="96:588">
        <p className="font-['Inter:Medium'] font-medium leading-[0.98] relative shrink-0 text-[48px] text-[color:var(--base\/ink,#101611)] tracking-[-1.44px] whitespace-nowrap" data-node-id="96:589">
        <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase w-[180px]" data-node-id="96:591">
        <p className="font-['Inter:Medium'] font-medium leading-[0.98] relative shrink-0 text-[40px] text-[color:var(--base\/ink,#101611)] tracking-[-1.2px] whitespace-nowrap" data-node-id="96:592">
        <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase w-[180px]" data-node-id="96:594">
        <p className="font-['Inter:Semi_Bold'] font-semibold leading-[1.1] relative shrink-0 text-[28px] text-[color:var(--base\/ink,#101611)] tracking-[-0.56px] whitespace-nowrap" data-node-id="96:595">
        <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase w-[180px]" data-node-id="96:597">
        <p className="font-['Inter:Semi_Bold'] font-semibold leading-[1.1] relative shrink-0 text-[24px] text-[color:var(--base\/ink,#101611)] tracking-[-0.48px] whitespace-nowrap" data-node-id="96:598">
      <div className="content-stretch flex gap-[24px] items-center leading-[1.2] relative shrink-0" data-node-id="96:599" data-name="Card Title 18">
        <p className="font-['IBM_Plex_Mono:Regular'] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase w-[180px]" data-node-id="96:600">
        <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[18px] text-[color:var(--base\/ink,#101611)] tracking-[-0.18px] whitespace-nowrap" data-node-id="96:601">
        <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase w-[180px]" data-node-id="96:603">
        <p className="font-['Inter:Semi_Bold'] font-semibold leading-none relative shrink-0 text-[18px] text-[color:var(--base\/ink,#101611)] tracking-[-1.44px] whitespace-nowrap" data-node-id="96:604">
        <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase w-[180px]" data-node-id="96:606">
        <p className="font-['Inter:Regular'] font-normal leading-[1.45] relative shrink-0 text-[15px] text-[color:var(--base\/ink,#101611)] whitespace-nowrap" data-node-id="96:607">
        <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase w-[180px]" data-node-id="96:609">
        <p className="font-['Inter:Regular'] font-normal leading-[1.45] relative shrink-0 text-[14px] text-[color:var(--base\/ink,#101611)] whitespace-nowrap" data-node-id="96:610">
        <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase w-[180px]" data-node-id="96:612">
        <p className="font-['Inter:Medium'] font-medium leading-none relative shrink-0 text-[14px] text-[color:var(--base\/ink,#101611)] whitespace-nowrap" data-node-id="96:613">
      <div className="content-stretch flex font-['IBM_Plex_Mono:Regular'] gap-[24px] items-center leading-[1.2] relative shrink-0 text-[11px]" data-node-id="96:614" data-name="Utility 11">
        <p className="relative shrink-0 text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase w-[180px]" data-node-id="96:615">
      <div className="content-stretch flex font-['IBM_Plex_Mono:Regular'] gap-[24px] items-center leading-[1.2] relative shrink-0 text-[11px] tracking-[0.44px] uppercase" data-node-id="96:617" data-name="Utility Caps 11">
      <div className="content-stretch flex gap-[24px] items-center relative shrink-0 uppercase" data-node-id="96:620" data-name="Micro 10">
        <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] w-[180px]" data-node-id="96:621">
        <p className="font-['IBM_Plex_Mono:Medium'] leading-[1.1] relative shrink-0 text-[10px] text-[color:var(--base\/ink,#101611)] tracking-[0.4px] whitespace-nowrap" data-node-id="96:622">
These styles are contained in the design: Ryft/Heading 28: Font(family: "Inter", style: Semi Bold, size: 28, weight: 600, lineHeight: 1.100000023841858, letterSpacing: -2), Ryft/Utility 11: Font(family: "IBM Plex Mono", style: Regular, size: 11, weight: 400, lineHeight: 1.2000000476837158, letterSpacing: 0), Ryft/Utility Caps 11: Font(family: "IBM Plex Mono", style: Regular, size: 11, weight: 400, lineHeight: 1.2000000476837158, letterSpacing: 4), Ryft/Hero 48: Font(family: "Inter", style: Medium, size: 48, weight: 500, lineHeight: 0.9800000190734863, letterSpacing: -3), Ryft/Hero 40: Font(family: "Inter", style: Medium, size: 40, weight: 500, lineHeight: 0.9800000190734863, letterSpacing: -3), Ryft/Heading 24: Font(family: "Inter", style: Semi Bold, size: 24, weight: 600, lineHeight: 1.100000023841858, letterSpacing: -2), Ryft/Card Title 18: Font(family: "Inter", style: Medium, size: 18, weight: 500, lineHeight: 1.2000000476837158, letterSpacing: -1), Ryft/Wordmark 18: Font(family: "Inter", style: Semi Bold, size: 18, weight: 600, lineHeight: 1, letterSpacing: -8), Ryft/Body 15: Font(family: "Inter", style: Regular, size: 15, weight: 400, lineHeight: 1.4500000476837158, letterSpacing: 0), Ryft/Body Small 14: Font(family: "Inter", style: Regular, size: 14, weight: 400, lineHeight: 1.4500000476837158, letterSpacing: 0), Ryft/Button 14: Font(family: "Inter", style: Medium, size: 14, weight: 500, lineHeight: 1, letterSpacing: 0), Ryft/Micro 10: Font(family: "IBM Plex Mono", style: Medium, size: 10, weight: 500, lineHeight: 1.100000023841858, letterSpacing: 4).
```
