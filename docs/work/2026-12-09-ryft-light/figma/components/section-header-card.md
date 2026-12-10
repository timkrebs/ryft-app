# Today section header and card

Heute `97:484` → Inhalt `97:487` → Brief `97:523`. Brief is the smallest enclosing frame with the Aufbauen/Warum header and the full bordered card.

| Property or layer | Measured value |
| --- | --- |
| Card · 97:523 | 353 × 450 pt at (0, 418) within Inhalt, 20 pt from the screen sides. `paper` fill, 1 pt solid `line` all sides, radius 0, no shadow. |
| Card layout | 16 pt padding each side inside the border, 4 pt vertical gap. Figma places the first child at (17, 17) with width 321 pt. |
| Header · 97:524 | 321 × 22 pt, transparent, padding 0 each side, vertically centred with title leading and action trailing |
| Header title · 97:525 | Aufbauen · `cardTitle` · `ink` |
| Header action · 97:526–97:528 | Warum · `utilityCaps` · `muted`, 4 pt to the vertically centred 12 × 12 pt chevron. Export bounds imply a 1.2 pt stroke. SVG paint is unspecified in the reference code |
| Description · 97:531 | Du bist erholt und deine Last liegt im üblichen Bereich. · `bodySmall` · `muted`, 321 × 40 pt |
| Before Training · 97:532 | 6 pt spacer with 4 pt gaps on both sides (14 pt clear) |
| Training / Energie / Schlafenszeit · 97:533 / 607 / 624 | 321 pt wide, heights 102 / 127 / 47 pt. Top rule 1 pt `line`, inherited `paper` ground. Padding top/bottom 12 pt, left/right 0. First two sections have 8 pt from header to content. |
| Section headers · 97:534 / 608 / 625 | 321 × 22 pt, baseline aligned, label and value at opposite ends |
| Section labels · 97:535 / 609 / 626 | Training · Ziel-Belastung, Energie, Schlafenszeit heute · `utilityCaps` · `muted` |
| Section values · 97:536 / 610 / 627 | 11,2–15,2 / 2.900 kcal / 22:30–23:00 · `body` · `ink` |
| Scale · 97:537–97:538 / 97:602 | Ruler 321 × 30 pt, 4 pt to scale row. Ordinary ticks 1 × 8 pt, highlighted ticks 1.5 × 16 pt. Pointer head 10 × 7 pt, stem 1.5 × 21 pt. Paint is in the referenced SVG. |
| Scale labels · 97:603–97:606 | 0 / 7 / 14 / 21 · `utility` · `muted`, distributed across 321 pt |
| Macro rows · 97:611 | 321 × 20 pt per row, 6 pt between rows, 4 pt between mark, expanding label and trailing value |
| Macro marks · 97:613 / 8962 / 8963 | Protein 7 × 7 pt solid `ink`, carbohydrate 8 × 8 pt with a 1.6 pt `ink` outline, fat 8 × 8 pt solid `ink`. All square. |
| Macro labels · 97:614 / 618 / 622 | Protein / Kohlenhydrate / Fett · `utilityCaps` · `muted` |
| Macro values · 97:615 / 619 / 623 | 112 g / 434 g / 80 g · `bodySmall` · `ink` |
| Status group · 97:628–97:629 | 4 pt spacer plus 4 pt gaps above and below it. Wrapping group 321 × 40 pt, 14 pt between items horizontally and vertically. |
| Status marks · 97:8964–97:8966 | Three 8 × 8 pt square `ink` fills with no line, radius 0. Each sits 6 pt before its label, vertically centred at y = 2.5 in its 13 pt row. |
| Status labels · 97:632 / 635 / 638 | Training gemessen / Erholung gemessen / Energie gemessen · `utilityCaps` · `muted` |
| Checkmark | not in Figma, derived from tokens |

<details>
<summary>Raw Figma reference code · 97:523</summary>

```tsx
const assetPathPrefix = "https://www.figma.com/api/mcp/asset/364a834a-ede1-4f9f-bec1-1f762af471f1";
const imgGroup = `${assetPathPrefix}/30dba.svg`;
const imgLineal = `${assetPathPrefix}/fb51b.svg`;

export default function Brief() {
  return (
    <div className="bg-[var(--base\/paper,white)] border border-[var(--base\/line,#cdd7cd)] border-solid content-stretch flex flex-col gap-[4px] items-start p-[16px] relative size-full" data-node-id="97:523" data-name="Brief">
      <div className="content-stretch flex items-center justify-between relative shrink-0 w-[321px]" data-node-id="97:524" data-name="Haltung">
        <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[1.2] not-italic relative shrink-0 text-[18px] text-[color:var(--base\/ink,#101611)] tracking-[-0.18px] whitespace-nowrap" data-node-id="97:525">
          Aufbauen
        </p>
        <a className="content-stretch cursor-pointer flex gap-[4px] items-center relative shrink-0" data-node-id="97:526" data-name="Warum">
          <p className="[word-break:break-word] font-['IBM_Plex_Mono:Regular'] leading-[1.2] not-italic relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] text-left tracking-[0.44px] uppercase whitespace-nowrap" data-node-id="97:527">
            Warum
          </p>
          <div className="overflow-clip relative shrink-0 size-[12px]" data-node-id="97:528" data-name="icon/chev">
            <div className="absolute inset-[21.88%_34.38%_21.88%_37.5%]" data-node-id="97:529" data-name="Group">
              <div className="absolute inset-[-8.89%_-17.78%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </a>
      </div>
      <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[1.45] not-italic relative shrink-0 text-[14px] text-[color:var(--base\/muted,#505b52)] w-[321px]" data-node-id="97:531">
        Du bist erholt und deine Last liegt im üblichen Bereich.
      </p>
      <div className="h-[6px] relative shrink-0 w-[8px]" data-node-id="97:532" data-name="Abstand 6" />
      <div className="border-[var(--base\/line,#cdd7cd)] border-solid border-t content-stretch flex flex-col gap-[8px] items-start py-[12px] relative shrink-0 w-[321px]" data-node-id="97:533" data-name="Brief · Training · Ziel-Belastung">
        <div className="[word-break:break-word] content-stretch flex items-baseline justify-between not-italic relative shrink-0 w-[321px] whitespace-nowrap" data-node-id="97:534" data-name="Kopf">
          <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase" data-node-id="97:535">
            Training · Ziel-Belastung
          </p>
          <p className="font-['Inter:Regular'] font-normal leading-[1.45] relative shrink-0 text-[15px] text-[color:var(--base\/ink,#101611)]" data-node-id="97:536">
            11,2–15,2
          </p>
        </div>
        <div className="content-stretch flex flex-col gap-[4px] items-start relative shrink-0 w-[321px]" data-node-id="97:537" data-name="Lineal mit Skala">
          <div className="h-[30px] relative shrink-0 w-[321px]" data-node-id="97:538" data-name="Lineal">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgLineal} />
          </div>
          <div className="[word-break:break-word] content-stretch flex font-['IBM_Plex_Mono:Regular'] items-start justify-between leading-[1.2] not-italic relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] w-[321px] whitespace-nowrap" data-node-id="97:602" data-name="Skala">
            <p className="relative shrink-0" data-node-id="97:603">
              0
            </p>
            <p className="relative shrink-0" data-node-id="97:604">
              7
            </p>
            <p className="relative shrink-0" data-node-id="97:605">
              14
            </p>
            <p className="relative shrink-0" data-node-id="97:606">
              21
            </p>
          </div>
        </div>
      </div>
      <div className="border-[var(--base\/line,#cdd7cd)] border-solid border-t content-stretch flex flex-col gap-[8px] items-start py-[12px] relative shrink-0 w-[321px]" data-node-id="97:607" data-name="Brief · Energie">
        <div className="[word-break:break-word] content-stretch flex items-baseline justify-between not-italic relative shrink-0 w-[321px] whitespace-nowrap" data-node-id="97:608" data-name="Kopf">
          <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase" data-node-id="97:609">
            Energie
          </p>
          <p className="font-['Inter:Regular'] font-normal leading-[1.45] relative shrink-0 text-[15px] text-[color:var(--base\/ink,#101611)]" data-node-id="97:610">
            2.900 kcal
          </p>
        </div>
        <div className="content-stretch flex flex-col gap-[6px] items-center relative shrink-0 w-full" data-node-id="97:611" data-name="Makros">
          <div className="content-stretch flex gap-[4px] items-center relative shrink-0 w-full" data-node-id="97:612" data-name="Protein">
            <div className="bg-[var(--base\/ink,#101611)] relative shrink-0 size-[7px]" data-node-id="97:613" data-name="Protein-Form" />
            <p className="[word-break:break-word] flex-[1_0_0] font-['IBM_Plex_Mono:Regular'] leading-[1.2] min-w-px not-italic relative text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase" data-node-id="97:614">
              Protein
            </p>
            <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[1.45] not-italic relative shrink-0 text-[14px] text-[color:var(--base\/ink,#101611)] whitespace-nowrap" data-node-id="97:615">
              112 g
            </p>
          </div>
          <div className="content-stretch flex gap-[4px] items-center relative shrink-0 w-full" data-node-id="97:616" data-name="Kohlenhydrate">
            <div className="border-[1.6px] border-[var(--base\/ink,#101611)] border-solid relative shrink-0 size-[8px]" data-node-id="97:8962" data-name="Kohlenhydrat-Form" />
            <p className="[word-break:break-word] flex-[1_0_0] font-['IBM_Plex_Mono:Regular'] leading-[1.2] min-w-px not-italic relative text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase" data-node-id="97:618">
              Kohlenhydrate
            </p>
            <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[1.45] not-italic relative shrink-0 text-[14px] text-[color:var(--base\/ink,#101611)] whitespace-nowrap" data-node-id="97:619">
              434 g
            </p>
          </div>
          <div className="content-stretch flex gap-[4px] items-center relative shrink-0 w-full" data-node-id="97:620" data-name="Fett">
            <div className="bg-[var(--base\/ink,#101611)] relative shrink-0 size-[8px]" data-node-id="97:8963" data-name="Fett-Form" />
            <p className="[word-break:break-word] flex-[1_0_0] font-['IBM_Plex_Mono:Regular'] leading-[1.2] min-w-px not-italic relative text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase" data-node-id="97:622">
              Fett
            </p>
            <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[1.45] not-italic relative shrink-0 text-[14px] text-[color:var(--base\/ink,#101611)] whitespace-nowrap" data-node-id="97:623">
              80 g
            </p>
          </div>
        </div>
      </div>
      <div className="border-[var(--base\/line,#cdd7cd)] border-solid border-t content-stretch flex flex-col items-start py-[12px] relative shrink-0 w-[321px]" data-node-id="97:624" data-name="Brief · Schlafenszeit heute">
        <div className="[word-break:break-word] content-stretch flex items-baseline justify-between not-italic relative shrink-0 w-[321px] whitespace-nowrap" data-node-id="97:625" data-name="Kopf">
          <p className="font-['IBM_Plex_Mono:Regular'] leading-[1.2] relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase" data-node-id="97:626">
            Schlafenszeit heute
          </p>
          <p className="font-['Inter:Regular'] font-normal leading-[1.45] relative shrink-0 text-[15px] text-[color:var(--base\/ink,#101611)]" data-node-id="97:627">
            22:30–23:00
          </p>
        </div>
      </div>
      <div className="h-[4px] relative shrink-0 w-[8px]" data-node-id="97:628" data-name="Abstand 4" />
      <div className="content-start flex flex-wrap gap-[14px] items-start relative shrink-0 w-[321px]" data-node-id="97:629" data-name="Sicherheit">
        <div className="content-stretch flex gap-[6px] items-center relative shrink-0" data-node-id="97:630" data-name="Status">
          <div className="bg-[var(--base\/ink,#101611)] relative shrink-0 size-[8px]" data-node-id="97:8964" data-name="Marke/gemessen" />
          <p className="[word-break:break-word] font-['IBM_Plex_Mono:Regular'] leading-[1.2] not-italic relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase whitespace-nowrap" data-node-id="97:632">
            Training gemessen
          </p>
        </div>
        <div className="content-stretch flex gap-[6px] items-center relative shrink-0" data-node-id="97:633" data-name="Status">
          <div className="bg-[var(--base\/ink,#101611)] relative shrink-0 size-[8px]" data-node-id="97:8965" data-name="Marke/gemessen" />
          <p className="[word-break:break-word] font-['IBM_Plex_Mono:Regular'] leading-[1.2] not-italic relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase whitespace-nowrap" data-node-id="97:635">
            Erholung gemessen
          </p>
        </div>
        <div className="content-stretch flex gap-[6px] items-center relative shrink-0" data-node-id="97:636" data-name="Status">
          <div className="bg-[var(--base\/ink,#101611)] relative shrink-0 size-[8px]" data-node-id="97:8966" data-name="Marke/gemessen" />
          <p className="[word-break:break-word] font-['IBM_Plex_Mono:Regular'] leading-[1.2] not-italic relative shrink-0 text-[11px] text-[color:var(--base\/muted,#505b52)] tracking-[0.44px] uppercase whitespace-nowrap" data-node-id="97:638">
            Energie gemessen
          </p>
        </div>
      </div>
    </div>
  );
}
```

</details>

<details>
<summary>Raw Today frame metadata · 97:484</summary>

```xml
<frame id="97:484" name="t1 · Heute" x="0" y="1800" width="393" height="1052">
  <frame id="97:487" name="Inhalt" x="20" y="56" width="353" height="916">
    <instance id="97:488" name="Ryft/Kopf/Marke" x="0" y="0" width="353" height="44" />
    <frame id="97:489" name="Abstand 14" x="0" y="44" width="8" height="14" />
    <frame id="97:490" name="Orbit" x="0" y="58" width="353" height="236">
      <frame id="97:491" name="Orbit-Anzeige" x="58.5" y="0" width="236" height="236">
        <frame id="97:492" name="Orbit" x="0" y="0" width="236" height="236" />
        <frame id="97:502" name="Mitte" x="80.5" y="80" width="84" height="62">
          <text id="97:503" name="72" x="14" y="0" width="56" height="47" />
          <text id="97:504" name="Bereitschaft" x="0" y="49" width="84" height="13" />
        </frame>
      </frame>
    </frame>
    <frame id="97:505" name="Abstand 16" x="0" y="294" width="8" height="16" />
    <frame id="97:506" name="Kacheln" x="0" y="310" width="353" height="92">
      <frame id="97:507" name="Kachel · Erholung" x="0" y="0" width="112" height="92">
        <text id="97:508" name="Erholung" x="13" y="13" width="56" height="13" />
        <frame id="97:509" name="Wert" x="13" y="55" width="39" height="26">
          <text id="97:510" name="72" x="0" y="0" width="29" height="26" />
          <text id="97:511" name="%" x="32" y="11" width="7" height="13" />
        </frame>
      </frame>
      <frame id="97:512" name="Kachel · Schlaf" x="120.5" y="0" width="112" height="92">
        <text id="97:513" name="Schlaf" x="13" y="13" width="42" height="13" />
        <frame id="97:514" name="Wert" x="13" y="55" width="41" height="26">
          <text id="97:515" name="84" x="0" y="0" width="31" height="26" />
          <text id="97:516" name="%" x="34" y="11" width="7" height="13" />
        </frame>
      </frame>
      <frame id="97:517" name="Kachel · Belastung" x="241" y="0" width="112" height="92">
        <text id="97:518" name="Belastung" x="13" y="13" width="63" height="13" />
        <frame id="97:519" name="Wert" x="13" y="55" width="81" height="26">
          <text id="97:520" name="8,4" x="0" y="0" width="38" height="26" />
          <text id="97:521" name="von 21" x="41" y="11" width="40" height="13" />
        </frame>
      </frame>
    </frame>
    <frame id="97:522" name="Abstand 16" x="0" y="402" width="8" height="16" />
    <frame id="97:523" name="Brief" x="0" y="418" width="353" height="450">
      <frame id="97:524" name="Haltung" x="17" y="17" width="321" height="22">
        <text id="97:525" name="Aufbauen" x="0" y="0" width="83" height="22" />
        <frame id="97:526" name="Warum" x="270" y="4.5" width="51" height="13">
          <text id="97:527" name="Warum" x="0" y="0" width="35" height="13" />
          <frame id="97:528" name="icon/chev" x="39" y="0.5" width="12" height="12" />
        </frame>
      </frame>
      <text id="97:531" name="Du bist erholt und deine Las" x="17" y="43" width="321" height="40" />
      <frame id="97:532" name="Abstand 6" x="17" y="87" width="8" height="6" />
      <frame id="97:533" name="Brief · Training · Ziel-Belastung" x="17" y="97" width="321" height="102">
        <frame id="97:534" name="Kopf" x="0" y="13" width="321" height="22">
          <text id="97:535" name="Training · Ziel-Belastung" x="0" y="5" width="176" height="13" />
          <text id="97:536" name="11,2–15,2" x="257" y="0" width="64" height="22" />
        </frame>
        <frame id="97:537" name="Lineal mit Skala" x="0" y="43" width="321" height="47">
          <frame id="97:538" name="Lineal" x="0" y="0" width="321" height="30">
            <vector id="97:539" name="Vector" x="0.5" y="14" width="1" height="8" />
            <vector id="97:540" name="Vector" x="5.820000171661377" y="14" width="1" height="8" />
            <vector id="97:541" name="Vector" x="11.130000114440918" y="14" width="1" height="8" />
            <vector id="97:542" name="Vector" x="16.450000762939453" y="14" width="1" height="8" />
            <vector id="97:543" name="Vector" x="21.770000457763672" y="14" width="1" height="8" />
            <vector id="97:544" name="Vector" x="27.079999923706055" y="14" width="1" height="8" />
            <vector id="97:545" name="Vector" x="32.400001525878906" y="14" width="1" height="8" />
            <vector id="97:546" name="Vector" x="37.720001220703125" y="14" width="1" height="8" />
            <vector id="97:547" name="Vector" x="43.029998779296875" y="14" width="1" height="8" />
            <vector id="97:548" name="Vector" x="48.349998474121094" y="14" width="1" height="8" />
            <vector id="97:549" name="Vector" x="53.66999816894531" y="14" width="1" height="8" />
            <vector id="97:550" name="Vector" x="58.97999954223633" y="14" width="1" height="8" />
            <vector id="97:551" name="Vector" x="64.30000305175781" y="14" width="1" height="8" />
            <vector id="97:552" name="Vector" x="69.62000274658203" y="14" width="1" height="8" />
            <vector id="97:553" name="Vector" x="74.93000030517578" y="14" width="1" height="8" />
            <vector id="97:554" name="Vector" x="80.25" y="14" width="1" height="8" />
            <vector id="97:555" name="Vector" x="85.56999969482422" y="14" width="1" height="8" />
            <vector id="97:556" name="Vector" x="90.87999725341797" y="14" width="1" height="8" />
            <vector id="97:557" name="Vector" x="96.19999694824219" y="14" width="1" height="8" />
            <vector id="97:558" name="Vector" x="101.5199966430664" y="14" width="1" height="8" />
            <vector id="97:559" name="Vector" x="106.83000183105469" y="14" width="1" height="8" />
            <vector id="97:560" name="Vector" x="112.1500015258789" y="14" width="1" height="8" />
            <vector id="97:561" name="Vector" x="117.47000122070312" y="14" width="1" height="8" />
            <vector id="97:562" name="Vector" x="122.77999877929688" y="14" width="1" height="8" />
            <vector id="97:563" name="Vector" x="128.10000610351562" y="14" width="1" height="8" />
            <vector id="97:564" name="Vector" x="133.4199981689453" y="14" width="1" height="8" />
            <vector id="97:565" name="Vector" x="138.72999572753906" y="14" width="1" height="8" />
            <vector id="97:566" name="Vector" x="144.0500030517578" y="14" width="1" height="8" />
            <vector id="97:567" name="Vector" x="149.3699951171875" y="14" width="1" height="8" />
            <vector id="97:568" name="Vector" x="154.67999267578125" y="14" width="1" height="8" />
            <vector id="97:569" name="Vector" x="160" y="14" width="1" height="8" />
            <vector id="97:570" name="Vector" x="165.32000732421875" y="14" width="1" height="8" />
            <vector id="97:571" name="Vector" x="170.3800048828125" y="10" width="1.5" height="16" />
            <vector id="97:572" name="Vector" x="175.6999969482422" y="10" width="1.5" height="16" />
            <vector id="97:573" name="Vector" x="181.02000427246094" y="10" width="1.5" height="16" />
            <vector id="97:574" name="Vector" x="186.3300018310547" y="10" width="1.5" height="16" />
            <vector id="97:575" name="Vector" x="191.64999389648438" y="10" width="1.5" height="16" />
            <vector id="97:576" name="Vector" x="196.97000122070312" y="10" width="1.5" height="16" />
            <vector id="97:577" name="Vector" x="202.27999877929688" y="10" width="1.5" height="16" />
            <vector id="97:578" name="Vector" x="207.60000610351562" y="10" width="1.5" height="16" />
            <vector id="97:579" name="Vector" x="212.9199981689453" y="10" width="1.5" height="16" />
            <vector id="97:580" name="Vector" x="218.22999572753906" y="10" width="1.5" height="16" />
            <vector id="97:581" name="Vector" x="223.5500030517578" y="10" width="1.5" height="16" />
            <vector id="97:582" name="Vector" x="228.8699951171875" y="10" width="1.5" height="16" />
            <vector id="97:583" name="Vector" x="234.42999267578125" y="14" width="1" height="8" />
            <vector id="97:584" name="Vector" x="239.75" y="14" width="1" height="8" />
            <vector id="97:585" name="Vector" x="245.07000732421875" y="14" width="1" height="8" />
            <vector id="97:586" name="Vector" x="250.3800048828125" y="14" width="1" height="8" />
            <vector id="97:587" name="Vector" x="255.6999969482422" y="14" width="1.0000152587890625" height="8" />
            <vector id="97:588" name="Vector" x="261.0199890136719" y="14" width="1" height="8" />
            <vector id="97:589" name="Vector" x="266.3299865722656" y="14" width="1" height="8" />
            <vector id="97:590" name="Vector" x="271.6499938964844" y="14" width="1" height="8" />
            <vector id="97:591" name="Vector" x="276.9700012207031" y="14" width="1" height="8" />
            <vector id="97:592" name="Vector" x="282.2799987792969" y="14" width="1" height="8" />
            <vector id="97:593" name="Vector" x="287.6000061035156" y="14" width="1" height="8" />
            <vector id="97:594" name="Vector" x="292.9200134277344" y="14" width="1" height="8" />
            <vector id="97:595" name="Vector" x="298.2300109863281" y="14" width="1" height="8" />
            <vector id="97:596" name="Vector" x="303.54998779296875" y="14" width="1" height="8" />
            <vector id="97:597" name="Vector" x="308.8699951171875" y="14" width="1" height="8" />
            <vector id="97:598" name="Vector" x="314.17999267578125" y="14" width="1" height="8" />
            <vector id="97:599" name="Vector" x="319.5" y="14" width="1" height="8" />
            <vector id="97:600" name="Vector" x="123.5999984741211" y="0" width="10.000007629394531" height="7" />
            <vector id="97:601" name="Vector" x="127.8499984741211" y="7" width="1.5000076293945312" height="21" />
          </frame>
          <frame id="97:602" name="Skala" x="0" y="34" width="321" height="13">
            <text id="97:603" name="0" x="0" y="0" width="7" height="13" />
            <text id="97:604" name="7" x="100" y="0" width="7" height="13" />
            <text id="97:605" name="14" x="200" y="0" width="14" height="13" />
            <text id="97:606" name="21" x="307" y="0" width="14" height="13" />
          </frame>
        </frame>
      </frame>
      <frame id="97:607" name="Brief · Energie" x="17" y="203" width="321" height="127">
        <frame id="97:608" name="Kopf" x="0" y="13" width="321" height="22">
          <text id="97:609" name="Energie" x="0" y="5" width="49" height="13" />
          <text id="97:610" name="2.900 kcal" x="247" y="0" width="74" height="22" />
        </frame>
        <frame id="97:611" name="Makros" x="0" y="43" width="321" height="72">
          <frame id="97:612" name="Protein" x="0" y="0" width="321" height="20">
            <rounded-rectangle id="97:613" name="Protein-Form" x="0" y="6.5" width="7" height="7" />
            <text id="97:614" name="Protein" x="11" y="3.5" width="272" height="13" />
            <text id="97:615" name="112 g" x="287" y="0" width="34" height="20" />
          </frame>
          <frame id="97:616" name="Kohlenhydrate" x="0" y="26" width="321" height="20">
            <rounded-rectangle id="97:8962" name="Kohlenhydrat-Form" x="0" y="6" width="8" height="8" />
            <text id="97:618" name="Kohlenhydrate" x="12" y="3.5" width="265" height="13" />
            <text id="97:619" name="434 g" x="281" y="0" width="40" height="20" />
          </frame>
          <frame id="97:620" name="Fett" x="0" y="52" width="321" height="20">
            <rounded-rectangle id="97:8963" name="Fett-Form" x="0" y="6" width="8" height="8" />
            <text id="97:622" name="Fett" x="12" y="3.5" width="275" height="13" />
            <text id="97:623" name="80 g" x="291" y="0" width="30" height="20" />
          </frame>
        </frame>
      </frame>
      <frame id="97:624" name="Brief · Schlafenszeit heute" x="17" y="334" width="321" height="47">
        <frame id="97:625" name="Kopf" x="0" y="13" width="321" height="22">
          <text id="97:626" name="Schlafenszeit heute" x="0" y="5" width="134" height="13" />
          <text id="97:627" name="22:30–23:00" x="230" y="0" width="91" height="22" />
        </frame>
      </frame>
      <frame id="97:628" name="Abstand 4" x="17" y="385" width="8" height="4" />
      <frame id="97:629" name="Sicherheit" x="17" y="393" width="321" height="40">
        <frame id="97:630" name="Status" x="0" y="0" width="134" height="13">
          <rounded-rectangle id="97:8964" name="Marke/gemessen" x="0" y="2.5" width="8" height="8" />
          <text id="97:632" name="Training gemessen" x="14" y="0" width="120" height="13" />
        </frame>
        <frame id="97:633" name="Status" x="148" y="0" width="134" height="13">
          <rounded-rectangle id="97:8965" name="Marke/gemessen" x="0" y="2.5" width="8" height="8" />
          <text id="97:635" name="Erholung gemessen" x="14" y="0" width="120" height="13" />
        </frame>
        <frame id="97:636" name="Status" x="0" y="27" width="127" height="13">
          <rounded-rectangle id="97:8966" name="Marke/gemessen" x="0" y="2.5" width="8" height="8" />
          <text id="97:638" name="Energie gemessen" x="14" y="0" width="113" height="13" />
        </frame>
      </frame>
    </frame>
    <frame id="97:639" name="Abstand 4" x="0" y="868" width="8" height="4" />
    <frame id="97:640" name="Status setzen" x="0" y="872" width="353" height="44">
      <text id="97:641" name="Fühlst du dich nicht gut? St" x="48" y="12" width="257" height="20" />
    </frame>
  </frame>
  <instance id="97:642" name="Ryft/Tabs/Heute" x="0" y="992" width="393" height="64" />
</frame>
```

</details>
