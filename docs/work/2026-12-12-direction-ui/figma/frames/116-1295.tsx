const assetPathPrefix = "https://www.figma.com/api/mcp/asset/8d24d7e2-4343-4aa9-908d-4192c63c158c";
const imgIcon = `${assetPathPrefix}/f80c4bd617d3df0c.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgAvatar = `${assetPathPrefix}/6d6758ea97812253.svg`;
const imgIcon5 = `${assetPathPrefix}/e15b4c8113a9c517.svg`;
const imgIcon6 = `${assetPathPrefix}/a72270838abe99a0.svg`;
const imgIcon7 = `${assetPathPrefix}/7da7fa8abeec696d.svg`;
const imgIcon8 = `${assetPathPrefix}/94a13e03d3f0a156.svg`;
const imgIcon9 = `${assetPathPrefix}/1b41c4f8a43a12b2.svg`;
const imgIcon10 = `${assetPathPrefix}/152aca5e5b05b76b.svg`;
const imgStateDot = `${assetPathPrefix}/d6e05d93c0868b6c.svg`;
const imgTrend = `${assetPathPrefix}/d95ba910eb28d003.svg`;
const imgIcon11 = `${assetPathPrefix}/41e592132120faa7.svg`;
const imgTrend1 = `${assetPathPrefix}/6519d68cd84ac084.svg`;
const imgIcon12 = `${assetPathPrefix}/440920e935dd4dab.svg`;
const imgBars = `${assetPathPrefix}/2932eba5a051a1a7.svg`;
const imgIcon13 = `${assetPathPrefix}/5e19259348cbeb0d.svg`;
const imgBars1 = `${assetPathPrefix}/def283e196f599c2.svg`;
const imgIcon14 = `${assetPathPrefix}/3e96a1b77b3508b1.svg`;
const imgTrend2 = `${assetPathPrefix}/be67117a013fb43e.svg`;
const imgIcon15 = `${assetPathPrefix}/815ddea81843db88.svg`;
const imgIcon16 = `${assetPathPrefix}/6d43c4235adfa0b9.svg`;
const imgHitQuickAdd = `${assetPathPrefix}/80282225fa1335d1.svg`;

type TabBarProps = {
  className?: string;
  active?: "Health";
};

function TabBar({ className, active = "Health" }: TabBarProps) {
  return (
    <div className={className || "h-[62px] relative w-[363px]"} data-node-id="131:598">
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[62px] left-0 overflow-clip rounded-[31px] shadow-[0px_10px_28px_0px_#14141f24] top-0 w-[296px]" data-node-id="131:599" data-name="Tab bar">
        <div className="absolute left-[28px] size-[22px] top-[9px]" data-node-id="131:600" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[39.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:602">
          Today
        </p>
        <div className="absolute left-[100px] size-[22px] top-[9px]" data-node-id="131:603" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon1} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[111.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:606">
          Train
        </p>
        <div className="absolute left-[172px] size-[22px] top-[9px]" data-node-id="131:607" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon2} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[183px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:609">
          Fuel
        </p>
        <div className="absolute bg-[#e9e9ed] h-[50px] left-[222px] rounded-[25px] top-[5px] w-[66px]" data-node-id="131:610" data-name="Active" />
        <div className="absolute left-[244px] size-[22px] top-[9px]" data-node-id="131:611" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon3} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[255px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:613">
          Health
        </p>
      </div>
      <div className="absolute left-[307px] size-[56px] top-[3px]" data-node-id="131:614" data-name="Quick add">
        <div className="absolute inset-[-32.14%_-50%_-67.86%_-50%]">
          <img alt="" className="block max-w-none size-full" src={imgQuickAdd} />
        </div>
      </div>
      <div className="absolute left-[324px] size-[22px] top-[20px]" data-node-id="131:615" data-name="Icon">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon4} />
      </div>
    </div>
  );
}

export default function Health() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="116:1295" data-name="Health">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="116:1296" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="116:1297">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="116:1298" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="116:1299" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="116:1305">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="116:1306" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="116:1307">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="116:1308">
        Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="116:1309">
        Health
      </p>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <div className="absolute bg-[var(--pure,white)] h-[116px] left-[14px] overflow-clip rounded-[24px] top-[164px] w-[365px]" data-node-id="116:1329" data-name="My Focus">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[12px] whitespace-nowrap" data-node-id="116:1330">
          My Focus
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[34px] whitespace-nowrap" data-node-id="116:1331">
          Key measurements for your goals
        </p>
        <div className="absolute left-[327px] size-[20px] top-[18px]" data-node-id="116:1332" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon5} />
        </div>
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[48px] left-[12px] overflow-clip rounded-[16px] top-[58px] w-[63px]" data-node-id="116:1334" data-name="HRV">
          <div className="absolute left-[21.5px] size-[20px] top-[6px]" data-node-id="116:1335" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[21px] not-italic text-[10px] text-[color:var(--carbon,#151515)] top-[30px] whitespace-nowrap" data-node-id="116:1337">
            HRV
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[81px] overflow-clip rounded-[16px] top-[58px] w-[63px]" data-node-id="116:1338" data-name="RHR">
          <div className="absolute left-[21.5px] size-[20px] top-[6px]" data-node-id="116:1339" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
          </div>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[31.5px] not-italic text-[10px] text-[color:var(--carbon,#151515)] text-center top-[30px] whitespace-nowrap" data-node-id="116:1341">
            RHR
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[150px] overflow-clip rounded-[16px] top-[58px] w-[63px]" data-node-id="116:1342" data-name="Sleep">
          <div className="absolute left-[21.5px] size-[20px] top-[6px]" data-node-id="116:1343" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon7} />
          </div>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[31.5px] not-italic text-[10px] text-[color:var(--carbon,#151515)] text-center top-[30px] whitespace-nowrap" data-node-id="116:1345">
            Sleep
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[219px] overflow-clip rounded-[16px] top-[58px] w-[63px]" data-node-id="116:1346" data-name="SpO₂">
          <div className="absolute left-[21.5px] size-[20px] top-[6px]" data-node-id="116:1347" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon8} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[19px] not-italic text-[10px] text-[color:var(--carbon,#151515)] top-[30px] whitespace-nowrap" data-node-id="116:1349">
            SpO₂
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[288px] overflow-clip rounded-[16px] top-[58px] w-[63px]" data-node-id="116:1350" data-name="Temp">
          <div className="absolute left-[21.5px] size-[20px] top-[6px]" data-node-id="116:1351" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon9} />
          </div>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[31.5px] not-italic text-[10px] text-[color:var(--carbon,#151515)] text-center top-[30px] whitespace-nowrap" data-node-id="116:1354">
            Temp
          </p>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[140px] left-[14px] overflow-clip rounded-[24px] top-[290px] w-[365px]" data-node-id="116:1355" data-name="Heart">
        <div className="absolute left-[16px] size-[16px] top-[12px]" data-node-id="116:1356" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon10} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[40px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="116:1358">
          HRV
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[39px] not-italic text-[#151515] text-[18px] top-[32px] whitespace-nowrap" data-node-id="124:492">
          68
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[66px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="116:1392">
          ms
        </p>
        <div className="absolute left-[89px] size-[6px] top-[43px]" data-node-id="137:1014" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[99px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="116:1393">
          +9% vs. 7d
        </p>
        <div className="absolute h-[30px] left-[225px] top-[30px] w-[124px]" data-node-id="116:1394" data-name="Trend">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgTrend} />
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[72px] w-[333px]" data-node-id="116:1397" data-name="Rectangle" />
        <div className="absolute left-[16px] size-[16px] top-[84px]" data-node-id="116:1398" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon11} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[40px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[83px] whitespace-nowrap" data-node-id="116:1400">
          Resting Heart Rate
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[40px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[104px] whitespace-nowrap" data-node-id="116:1401">
          53
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[66px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[111px] whitespace-nowrap" data-node-id="116:1402">
          bpm
        </p>
        <div className="absolute left-[96px] size-[6px] top-[115px]" data-node-id="137:1015" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[106px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[111px] whitespace-nowrap" data-node-id="116:1403">
          −3 bpm vs. 7d
        </p>
        <div className="absolute h-[30px] left-[225px] top-[100px] w-[124px]" data-node-id="116:1404" data-name="Trend">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgTrend1} />
        </div>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[88px] left-[14px] overflow-clip rounded-[20px] top-[440px] w-[177.5px]" data-node-id="116:1407" data-name="Sleep">
        <div className="absolute left-[14px] size-[16px] top-[12px]" data-node-id="116:1408" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon12} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[11px] whitespace-nowrap" data-node-id="116:1410">
          Sleep
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] text-left top-[38px] whitespace-nowrap" data-node-id="116:1411">
          7h 32m
        </p>
        <div className="absolute left-[14px] size-[6px] top-[68px]" data-node-id="137:1016" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[24px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-left top-[64px] whitespace-nowrap" data-node-id="116:1412">
          91%
        </p>
        <div className="absolute h-[30px] left-[96px] top-[44px] w-[70px]" data-node-id="116:1413" data-name="Bars">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgBars} />
        </div>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[88px] left-[201.5px] overflow-clip rounded-[20px] top-[440px] w-[177.5px]" data-node-id="116:1425" data-name="SpO₂">
        <div className="absolute left-[14px] size-[16px] top-[12px]" data-node-id="116:1426" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon13} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="116:1428">
          SpO₂
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[38px] whitespace-nowrap" data-node-id="116:1429">
          98%
        </p>
        <div className="absolute h-[30px] left-[96px] top-[44px] w-[70px]" data-node-id="116:1430" data-name="Bars">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgBars1} />
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[88px] left-[14px] overflow-clip rounded-[20px] top-[538px] w-[177.5px]" data-node-id="116:1442" data-name="Temp">
        <div className="absolute left-[14px] size-[16px] top-[12px]" data-node-id="116:1443" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon14} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="116:1446">
          Temp
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[38px] whitespace-nowrap" data-node-id="116:1447">
          36.5 °C
        </p>
        <div className="absolute left-[14px] size-[6px] top-[68px]" data-node-id="137:1017" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[24px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[64px] whitespace-nowrap" data-node-id="116:1448">
          −0.2 °C vs. 7d
        </p>
        <div className="absolute h-[26px] left-[100px] top-[36px] w-[66px]" data-node-id="116:1449" data-name="Trend">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgTrend2} />
        </div>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[88px] left-[201.5px] overflow-clip rounded-[20px] top-[538px] w-[177.5px]" data-node-id="116:1452" data-name="Trends">
        <div className="absolute left-[14px] size-[16px] top-[12px]" data-node-id="116:1453" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon15} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[11px] whitespace-nowrap" data-node-id="116:1455">
          Trends
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[38px] not-italic text-[12px] text-[color:var(--carbon,#151515)] text-left top-[40px] whitespace-nowrap" data-node-id="116:1456">
          View all metrics
        </p>
        <div className="absolute left-[146px] size-[20px] top-[34px]" data-node-id="116:1457" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon5} />
        </div>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[132px] left-[14px] overflow-clip rounded-[24px] top-[636px] w-[365px]" data-node-id="116:1459" data-name="Measurement timeline">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="116:1460">
          Measurement timeline
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[42px] whitespace-nowrap" data-node-id="116:1461">
          Today
        </p>
        <div className="absolute bg-[#7862e929] left-[16px] overflow-clip rounded-[8px] size-[24px] top-[66px]" data-node-id="116:1462" data-name="Icon tile">
          <div className="absolute left-[2px] size-[20px] top-[2px]" data-node-id="116:1463" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon16} />
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[50px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="116:1465">
          Sleep
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[272px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[70px] whitespace-nowrap" data-node-id="116:1466">
          7h 32m
        </p>
        <div className="absolute left-[327px] size-[20px] top-[68px]" data-node-id="116:1467" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon5} />
        </div>
      </div>
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1353" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1354" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1355" data-name="Hit Fuel" />
      <div className="absolute bg-[#ffffff00] h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1356" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1360" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}