const assetPathPrefix = "https://www.figma.com/api/mcp/asset/044233e8-7e4a-479d-976f-3bf81f5dcabf";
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
const imgLight1 = `${assetPathPrefix}/5830c05c8efbe9dc.svg`;
const imgLight2 = `${assetPathPrefix}/563362e6404a4b8c.svg`;
const imgLight3 = `${assetPathPrefix}/9bae8168ca2a030a.svg`;
const imgDot = `${assetPathPrefix}/d1522ee431e50023.svg`;
const imgSleepStages = `${assetPathPrefix}/079a331ed887681d.svg`;
const imgIcon7 = `${assetPathPrefix}/a72270838abe99a0.svg`;
const imgGroup = `${assetPathPrefix}/43a73f5946e31862.svg`;
const imgClose = `${assetPathPrefix}/413cf50c711154bd.svg`;
const imgGroup1 = `${assetPathPrefix}/dd5236af0d62b88b.svg`;
const imgGroup2 = `${assetPathPrefix}/1618dc2fb8f92c52.svg`;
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

export default function TodayAnnouncement() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="157:1782" data-name="Today · Announcement">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="157:1783" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="157:1784">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="157:1785" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="157:1786" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="157:1792">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="157:1793" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="157:1794">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="157:1795">
        Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="157:1796">
        Today
      </p>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[58px] left-[14px] overflow-clip rounded-[20px] top-[164px] w-[365px]" data-node-id="157:1798" data-name="Morning briefing">
        <div className="absolute bg-[#ff633421] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="157:1799" data-name="Icon tile">
          <div className="absolute left-[9px] size-[20px] top-[9px]" data-node-id="157:1800" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon5} />
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-left top-[11px] whitespace-nowrap" data-node-id="157:1802">
          Morning briefing
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[31px] whitespace-nowrap" data-node-id="157:1803">
          Recovery is high. Great day for a workout.
        </p>
        <div className="absolute left-[335px] size-[20px] top-[19px]" data-node-id="157:1804" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
        </div>
      </a>
      <a className="absolute bg-[var(--recovery,#24a567)] block cursor-pointer h-[180px] left-[14px] overflow-clip rounded-[24px] top-[372px] w-[177.5px]" data-node-id="157:1806" data-name="Recovery">
        <div className="absolute h-[170px] left-[-60px] top-[-60px] w-[190px]" data-node-id="157:1807" data-name="Light">
          <div className="absolute inset-[-27.06%_-24.21%]">
            <img alt="" className="block max-w-none size-full" src={imgLight1} />
          </div>
        </div>
        <div className="absolute h-[160px] left-[60px] top-[80px] w-[190px]" data-node-id="157:1808" data-name="Light">
          <div className="absolute inset-[-28.75%_-24.21%]">
            <img alt="" className="block max-w-none size-full" src={imgLight2} />
          </div>
        </div>
        <div className="absolute h-[80px] left-[120px] top-[140px] w-[90px]" data-node-id="157:1809" data-name="Light">
          <div className="absolute inset-[-37.5%_-33.33%]">
            <img alt="" className="block max-w-none size-full" src={imgLight3} />
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-left text-white top-[14px] whitespace-nowrap" data-node-id="157:1810">
          Recovery
        </p>
        <div className="absolute bg-[#ffffff42] content-stretch flex items-center left-[124px] overflow-clip px-[8px] py-[4px] rounded-[99px] top-[12px]" data-node-id="157:1811" data-name="Chip High">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[10px] text-center text-white whitespace-nowrap" data-node-id="157:1812">
            High
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[52px] text-left text-white top-[35px] tracking-[-1.56px] whitespace-nowrap" data-node-id="157:1813">
          82
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[81px] not-italic text-[15px] text-left text-white top-[72px] whitespace-nowrap" data-node-id="157:1814">
          %
        </p>
        <div className="absolute h-[50px] left-[16px] overflow-clip top-[100px] w-[146px]" data-node-id="157:1815" data-name="HRV bars">
          <div className="absolute bg-[#ffffff80] h-[7.5px] left-0 rounded-[2.5px] top-[41.8px] w-[5px]" data-node-id="157:1816" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[12.4px] left-[10px] rounded-[2.5px] top-[36.9px] w-[5px]" data-node-id="157:1817" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[7.5px] left-[21px] rounded-[2.5px] top-[41.8px] w-[5px]" data-node-id="157:1818" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[17.3px] left-[31px] rounded-[2.5px] top-[32px] w-[5px]" data-node-id="157:1819" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[12.4px] left-[41px] rounded-[2.5px] top-[36.9px] w-[5px]" data-node-id="157:1820" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[22.2px] left-[51px] rounded-[2.5px] top-[27.1px] w-[5px]" data-node-id="157:1821" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[17.3px] left-[61px] rounded-[2.5px] top-[32px] w-[5px]" data-node-id="157:1822" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[12.4px] left-[72px] rounded-[2.5px] top-[36.9px] w-[5px]" data-node-id="157:1823" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[22.2px] left-[82px] rounded-[2.5px] top-[27.1px] w-[5px]" data-node-id="157:1824" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[27.1px] left-[92px] rounded-[2.5px] top-[22.2px] w-[5px]" data-node-id="157:1825" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[22.2px] left-[102px] rounded-[2.5px] top-[27.1px] w-[5px]" data-node-id="157:1826" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[32px] left-[112px] rounded-[2.5px] top-[17.3px] w-[5px]" data-node-id="157:1827" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[27.1px] left-[123px] rounded-[2.5px] top-[22.2px] w-[5px]" data-node-id="157:1828" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[41.8px] left-[133px] rounded-[2.5px] top-[7.5px] w-[5px]" data-node-id="157:1829" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[46.7px] left-[143px] rounded-[2.5px] top-[2.6px] w-[5px]" data-node-id="157:1830" data-name="Bar" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[11px] text-left text-white top-[158px] whitespace-nowrap" data-node-id="157:1831">
          HRV 68
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[62px] not-italic text-[#ffffffd9] text-[11px] text-left top-[158px] whitespace-nowrap" data-node-id="157:1832">
          +9% vs. 7d
        </p>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[180px] left-[201.5px] overflow-clip rounded-[24px] top-[372px] w-[177.5px]" data-node-id="157:1833" data-name="Strain">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="157:1834">
          Strain
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[163px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[17px] whitespace-nowrap" data-node-id="157:1835">
          of target
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[#151515] text-[52px] top-[35px] tracking-[-1.56px] whitespace-nowrap" data-node-id="157:1836">
          12
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[72px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[72px] whitespace-nowrap" data-node-id="157:1837">
          %
        </p>
        <div className="absolute border-4 border-[#ff633447] border-solid h-[52px] left-[16px] rounded-[16px] top-[112px] w-[146px]" data-node-id="157:1838" data-name="Optimal range">
          <div className="absolute bg-[var(--strain,#ff6334)] h-[4px] left-[16px] rounded-[2px] top-[-4px] w-[34px]" data-node-id="157:1839" data-name="Rectangle" />
          <div className="absolute left-[44px] size-[12px] top-[-8px]" data-node-id="157:1840" data-name="Dot">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[39px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[7px] whitespace-nowrap" data-node-id="157:1841">
            64 – 91%
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[34px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[27px] whitespace-nowrap" data-node-id="157:1842">
            OPTIMAL RANGE
          </p>
        </div>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[206px] left-[14px] overflow-clip rounded-[24px] top-[562px] w-[365px]" data-node-id="157:1843" data-name="Sleep">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="157:1844">
          Sleep
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[348px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-right top-[16px] whitespace-nowrap" data-node-id="157:1845">
          Bed by 22:50
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[#151515] text-[44px] text-left top-[37px] tracking-[-1.32px] whitespace-nowrap" data-node-id="157:1846">
          91
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[70px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[66px] whitespace-nowrap" data-node-id="157:1847">
          %
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[95px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-left top-[66px] whitespace-nowrap" data-node-id="157:1848">
          7h 32m
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[97px] whitespace-nowrap" data-node-id="157:1849">
          Awake
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[118px] whitespace-nowrap" data-node-id="157:1850">
          REM
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[139px] whitespace-nowrap" data-node-id="157:1851">
          Light
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[160px] whitespace-nowrap" data-node-id="157:1852">
          Deep
        </p>
        <div className="absolute h-[90px] left-[62px] top-[94px] w-[284px]" data-node-id="157:1853" data-name="Sleep stages">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgSleepStages} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[62px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[186px] whitespace-nowrap" data-node-id="157:1886">
          23:38
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[190px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[186px] whitespace-nowrap" data-node-id="157:1887">
          03:00
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[321px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[186px] whitespace-nowrap" data-node-id="157:1888">
          07:10
        </p>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[150px] left-[14px] overflow-clip rounded-[24px] top-[778px] w-[365px]" data-node-id="157:1889" data-name="My Focus">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="157:1890">
          My Focus
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[35px] whitespace-nowrap" data-node-id="157:1891">
          Based on your goals
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[8px] overflow-clip rounded-[16px] top-[58px] w-[349px]" data-node-id="157:1892" data-name="HRV">
          <div className="absolute left-[14px] size-[20px] top-[14px]" data-node-id="157:1893" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon7} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[46px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[15px] whitespace-nowrap" data-node-id="157:1895">
            HRV
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[234px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="157:1896">
            68
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[258px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[18px] whitespace-nowrap" data-node-id="157:1897">
            ms
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[280px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="157:1898">
            +9%
          </p>
          <div className="absolute left-[320px] size-[20px] top-[14px]" data-node-id="157:1899" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
          </div>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[130px] left-[14px] overflow-clip rounded-[24px] top-[232px] w-[365px]" data-node-id="157:1925" data-name="Announcement card">
        <div className="absolute bg-[var(--volt,#d1fa38)] left-[14px] overflow-clip rounded-[12px] size-[40px] top-[14px]" data-node-id="I157:1925;157:1752" data-name="Icon tile">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="I157:1925;157:1753" data-name="Icon/sparkle">
            <div className="absolute inset-[15%_12.5%_17.5%_17.5%]" data-node-id="I157:1925;157:1754" data-name="Group">
              <div className="absolute inset-[-5.93%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[66px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[13px] whitespace-nowrap" data-node-id="I157:1925;157:1757">
          New
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[66px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[29px] whitespace-nowrap" data-node-id="I157:1925;157:1758">
          Bedtime and wake
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[18px] left-[66px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[51px] w-[283px]" data-node-id="I157:1925;157:1759">
          Set when you want to go to bed and when you get up, on a single dial.
        </p>
        <div className="absolute left-[323px] size-[28px] top-[12px]" data-node-id="I157:1925;157:1760" data-name="Close">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgClose} />
        </div>
        <div className="absolute left-[329px] overflow-clip size-[16px] top-[18px]" data-node-id="I157:1925;157:1761" data-name="Icon/x">
          <div className="absolute inset-1/4" data-node-id="I157:1925;157:1762" data-name="Group">
            <div className="absolute inset-[-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <div className="absolute content-stretch flex gap-[2px] items-center left-[66px] top-[96px]" data-node-id="I157:1925;157:1764" data-name="Link">
          <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="I157:1925;157:1765">
            Take a look
          </p>
          <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="I157:1925;157:1766" data-name="Icon/right">
            <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="I157:1925;157:1767" data-name="Group">
              <div className="absolute inset-[-6.67%_-13.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup2} />
              </div>
            </div>
          </div>
        </div>
      </div>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="157:1901" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="157:1902" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="157:1903" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="157:1904" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="157:1905" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[130px] left-[14px] top-[232px] w-[309px]" data-node-id="157:1943" data-name="Hit Announcement" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer left-[329px] size-[44px] top-[236px]" data-node-id="157:1945" data-name="Hit Dismiss" />
    </div>
  );
}
