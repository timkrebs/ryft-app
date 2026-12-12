const assetPathPrefix = "https://www.figma.com/api/mcp/asset/038d899f-0cfd-4b92-bb3d-683b97a97395";
const imgIcon = `${assetPathPrefix}/458e8711a51e9b49.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgAvatar = `${assetPathPrefix}/6d6758ea97812253.svg`;
const imgIcon5 = `${assetPathPrefix}/72b43669e4b8a489.svg`;
const imgIcon6 = `${assetPathPrefix}/e15b4c8113a9c517.svg`;
const imgDot = `${assetPathPrefix}/d1522ee431e50023.svg`;
const imgSleepStages = `${assetPathPrefix}/079a331ed887681d.svg`;
const imgIcon7 = `${assetPathPrefix}/a72270838abe99a0.svg`;
const imgStatusDot = `${assetPathPrefix}/030664a2362e29a5.svg`;
const imgHitQuickAdd = `${assetPathPrefix}/80282225fa1335d1.svg`;

type TabBarProps = {
  className?: string;
  active?: "Today";
};

function TabBar({ className, active = "Today" }: TabBarProps) {
  return (
    <div className={className || "h-[62px] relative w-[363px]"} data-node-id="131:541">
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[62px] left-0 overflow-clip rounded-[31px] shadow-[0px_10px_28px_0px_#14141f24] top-0 w-[296px]" data-node-id="131:542" data-name="Tab bar">
        <div className="absolute bg-[#e9e9ed] h-[50px] left-[6px] rounded-[25px] top-[5px] w-[66px]" data-node-id="131:543" data-name="Active" />
        <div className="absolute left-[28px] size-[22px] top-[9px]" data-node-id="131:544" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[39px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:546">
          Today
        </p>
        <div className="absolute left-[100px] size-[22px] top-[9px]" data-node-id="131:547" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon1} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[111.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:550">
          Train
        </p>
        <div className="absolute left-[172px] size-[22px] top-[9px]" data-node-id="131:551" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon2} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[183px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:553">
          Fuel
        </p>
        <div className="absolute left-[244px] size-[22px] top-[9px]" data-node-id="131:554" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon3} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[255px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:556">
          Health
        </p>
      </div>
      <div className="absolute left-[307px] size-[56px] top-[3px]" data-node-id="131:557" data-name="Quick add">
        <div className="absolute inset-[-32.14%_-50%_-67.86%_-50%]">
          <img alt="" className="block max-w-none size-full" src={imgQuickAdd} />
        </div>
      </div>
      <div className="absolute left-[324px] size-[22px] top-[20px]" data-node-id="131:558" data-name="Icon">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon4} />
      </div>
    </div>
  );
}

export default function TodayCalibrating() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="137:1701" data-name="Today · Calibrating">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="137:1702" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="137:1703">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="137:1704" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="137:1705" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="137:1711">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="137:1712" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="137:1713">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="137:1714">
        Night 3 of 7 · Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="137:1715">
        Today
      </p>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[58px] left-[14px] overflow-clip rounded-[20px] top-[164px] w-[365px]" data-node-id="137:1717" data-name="Morning briefing">
        <div className="absolute bg-[#ff633421] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="137:1718" data-name="Icon tile">
          <div className="absolute left-[9px] size-[20px] top-[9px]" data-node-id="137:1719" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon5} />
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-left top-[11px] whitespace-nowrap" data-node-id="137:1721">
          Building your baseline
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[31px] whitespace-nowrap" data-node-id="137:1722">
          Recovery appears after 7 nights.
        </p>
        <div className="absolute left-[335px] size-[20px] top-[19px]" data-node-id="137:1723" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
        </div>
      </a>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[180px] left-[14px] overflow-clip rounded-[24px] top-[232px] w-[177.5px]" data-node-id="137:1725" data-name="Recovery">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="137:1845">
          Recovery
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[52px] text-[color:var(--carbon,#151515)] text-left top-[36px] tracking-[-1.56px] whitespace-nowrap" data-node-id="137:1846">
          3
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[54px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-left top-[70px] whitespace-nowrap" data-node-id="137:1847">
          of 7 nights
        </p>
        <div className="absolute bg-[var(--carbon,#151515)] h-[6px] left-[16px] rounded-[3px] top-[112px] w-[17px]" data-node-id="137:1848" data-name="Night" />
        <div className="absolute bg-[var(--carbon,#151515)] h-[6px] left-[37px] rounded-[3px] top-[112px] w-[17px]" data-node-id="137:1849" data-name="Night" />
        <div className="absolute bg-[var(--carbon,#151515)] h-[6px] left-[58px] rounded-[3px] top-[112px] w-[17px]" data-node-id="137:1850" data-name="Night" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-[79px] rounded-[3px] top-[112px] w-[17px]" data-node-id="137:1851" data-name="Night" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-[100px] rounded-[3px] top-[112px] w-[17px]" data-node-id="137:1852" data-name="Night" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-[121px] rounded-[3px] top-[112px] w-[17px]" data-node-id="137:1853" data-name="Night" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-[142px] rounded-[3px] top-[112px] w-[17px]" data-node-id="137:1854" data-name="Night" />
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[134px] whitespace-nowrap" data-node-id="137:1855">
          Calibrating
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[152px] whitespace-nowrap" data-node-id="137:1856">
          Your baseline is forming.
        </p>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[180px] left-[201.5px] overflow-clip rounded-[24px] top-[232px] w-[177.5px]" data-node-id="137:1752" data-name="Strain">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="137:1753">
          Strain
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[163px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[17px] whitespace-nowrap" data-node-id="137:1754">
          of target
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[#151515] text-[52px] top-[35px] tracking-[-1.56px] whitespace-nowrap" data-node-id="137:1755">
          12
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[72px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[72px] whitespace-nowrap" data-node-id="137:1756">
          %
        </p>
        <div className="absolute border-4 border-[#ff633447] border-solid h-[52px] left-[16px] rounded-[16px] top-[112px] w-[146px]" data-node-id="137:1757" data-name="Optimal range">
          <div className="absolute bg-[var(--strain,#ff6334)] h-[4px] left-[16px] rounded-[2px] top-[-4px] w-[34px]" data-node-id="137:1758" data-name="Rectangle" />
          <div className="absolute left-[44px] size-[12px] top-[-8px]" data-node-id="137:1759" data-name="Dot">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[39px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[7px] whitespace-nowrap" data-node-id="137:1760">
            64 – 91%
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[34px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[27px] whitespace-nowrap" data-node-id="137:1761">
            OPTIMAL RANGE
          </p>
        </div>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[206px] left-[14px] overflow-clip rounded-[24px] top-[422px] w-[365px]" data-node-id="137:1762" data-name="Sleep">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="137:1763">
          Sleep
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[348px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-right top-[16px] whitespace-nowrap" data-node-id="137:1764">
          Bed by 22:50
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[#151515] text-[44px] text-left top-[37px] tracking-[-1.32px] whitespace-nowrap" data-node-id="137:1765">
          91
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[70px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[66px] whitespace-nowrap" data-node-id="137:1766">
          %
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[95px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-left top-[66px] whitespace-nowrap" data-node-id="137:1767">
          7h 32m
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[97px] whitespace-nowrap" data-node-id="137:1768">
          Awake
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[118px] whitespace-nowrap" data-node-id="137:1769">
          REM
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[139px] whitespace-nowrap" data-node-id="137:1770">
          Light
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[160px] whitespace-nowrap" data-node-id="137:1771">
          Deep
        </p>
        <div className="absolute h-[90px] left-[62px] top-[94px] w-[284px]" data-node-id="137:1772" data-name="Sleep stages">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgSleepStages} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[62px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[186px] whitespace-nowrap" data-node-id="137:1805">
          23:38
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[190px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[186px] whitespace-nowrap" data-node-id="137:1806">
          03:00
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[321px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[186px] whitespace-nowrap" data-node-id="137:1807">
          07:10
        </p>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[150px] left-[14px] overflow-clip rounded-[24px] top-[638px] w-[365px]" data-node-id="137:1808" data-name="My Focus">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="137:1809">
          My Focus
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[35px] whitespace-nowrap" data-node-id="137:1810">
          Based on your goals
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[8px] overflow-clip rounded-[16px] top-[58px] w-[349px]" data-node-id="137:1811" data-name="HRV">
          <div className="absolute left-[14px] size-[20px] top-[14px]" data-node-id="137:1812" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon7} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[46px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[15px] whitespace-nowrap" data-node-id="137:1814">
            HRV
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[234px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="137:1815">
            68
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[258px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[18px] whitespace-nowrap" data-node-id="137:1816">
            ms
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[280px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="137:1817">
            +9%
          </p>
          <div className="absolute left-[320px] size-[20px] top-[14px]" data-node-id="137:1818" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
          </div>
        </div>
      </div>
      <div className="absolute left-[24px] size-[7px] top-[105px]" data-node-id="137:1844" data-name="Status dot">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatusDot} />
      </div>
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1462" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1463" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1464" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1465" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1470" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}