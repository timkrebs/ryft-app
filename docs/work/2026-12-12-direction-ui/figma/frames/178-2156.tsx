const assetPathPrefix = "https://www.figma.com/api/mcp/asset/0090e552-2e5d-4f5c-9973-7f92811b5075";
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
const imgGroup = `${assetPathPrefix}/504fe269ffa76140.svg`;
const imgGroup1 = `${assetPathPrefix}/9e759db23d710c5d.svg`;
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

export default function TodayJournalPrompt() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="178:2156" data-name="Today · Journal prompt">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="178:2157" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="178:2158">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="178:2159" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="178:2160" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="178:2166">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="178:2167" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="178:2168">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="178:2169">
        Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="178:2170">
        Today
      </p>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[58px] left-[14px] overflow-clip rounded-[20px] top-[164px] w-[365px]" data-node-id="178:2172" data-name="Morning briefing">
        <div className="absolute bg-[#ff633421] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="178:2173" data-name="Icon tile">
          <div className="absolute left-[9px] size-[20px] top-[9px]" data-node-id="178:2174" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon5} />
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-left top-[11px] whitespace-nowrap" data-node-id="178:2176">
          Morning briefing
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[31px] whitespace-nowrap" data-node-id="178:2177">
          Recovery is high. Great day for a workout.
        </p>
        <div className="absolute left-[335px] size-[20px] top-[19px]" data-node-id="178:2178" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
        </div>
      </a>
      <a className="absolute bg-[var(--recovery,#24a567)] block cursor-pointer h-[180px] left-[14px] overflow-clip rounded-[24px] top-[300px] w-[177.5px]" data-node-id="178:2180" data-name="Recovery">
        <div className="absolute h-[170px] left-[-60px] top-[-60px] w-[190px]" data-node-id="178:2181" data-name="Light">
          <div className="absolute inset-[-27.06%_-24.21%]">
            <img alt="" className="block max-w-none size-full" src={imgLight1} />
          </div>
        </div>
        <div className="absolute h-[160px] left-[60px] top-[80px] w-[190px]" data-node-id="178:2182" data-name="Light">
          <div className="absolute inset-[-28.75%_-24.21%]">
            <img alt="" className="block max-w-none size-full" src={imgLight2} />
          </div>
        </div>
        <div className="absolute h-[80px] left-[120px] top-[140px] w-[90px]" data-node-id="178:2183" data-name="Light">
          <div className="absolute inset-[-37.5%_-33.33%]">
            <img alt="" className="block max-w-none size-full" src={imgLight3} />
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-left text-white top-[14px] whitespace-nowrap" data-node-id="178:2184">
          Recovery
        </p>
        <div className="absolute bg-[#ffffff42] content-stretch flex items-center left-[124px] overflow-clip px-[8px] py-[4px] rounded-[99px] top-[12px]" data-node-id="178:2185" data-name="Chip High">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[10px] text-center text-white whitespace-nowrap" data-node-id="178:2186">
            High
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[52px] text-left text-white top-[35px] tracking-[-1.56px] whitespace-nowrap" data-node-id="178:2187">
          82
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[81px] not-italic text-[15px] text-left text-white top-[72px] whitespace-nowrap" data-node-id="178:2188">
          %
        </p>
        <div className="absolute h-[50px] left-[16px] overflow-clip top-[100px] w-[146px]" data-node-id="178:2189" data-name="HRV bars">
          <div className="absolute bg-[#ffffff80] h-[7.5px] left-0 rounded-[2.5px] top-[41.8px] w-[5px]" data-node-id="178:2190" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[12.4px] left-[10px] rounded-[2.5px] top-[36.9px] w-[5px]" data-node-id="178:2191" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[7.5px] left-[21px] rounded-[2.5px] top-[41.8px] w-[5px]" data-node-id="178:2192" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[17.3px] left-[31px] rounded-[2.5px] top-[32px] w-[5px]" data-node-id="178:2193" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[12.4px] left-[41px] rounded-[2.5px] top-[36.9px] w-[5px]" data-node-id="178:2194" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[22.2px] left-[51px] rounded-[2.5px] top-[27.1px] w-[5px]" data-node-id="178:2195" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[17.3px] left-[61px] rounded-[2.5px] top-[32px] w-[5px]" data-node-id="178:2196" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[12.4px] left-[72px] rounded-[2.5px] top-[36.9px] w-[5px]" data-node-id="178:2197" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[22.2px] left-[82px] rounded-[2.5px] top-[27.1px] w-[5px]" data-node-id="178:2198" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[27.1px] left-[92px] rounded-[2.5px] top-[22.2px] w-[5px]" data-node-id="178:2199" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[22.2px] left-[102px] rounded-[2.5px] top-[27.1px] w-[5px]" data-node-id="178:2200" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[32px] left-[112px] rounded-[2.5px] top-[17.3px] w-[5px]" data-node-id="178:2201" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[27.1px] left-[123px] rounded-[2.5px] top-[22.2px] w-[5px]" data-node-id="178:2202" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[41.8px] left-[133px] rounded-[2.5px] top-[7.5px] w-[5px]" data-node-id="178:2203" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[46.7px] left-[143px] rounded-[2.5px] top-[2.6px] w-[5px]" data-node-id="178:2204" data-name="Bar" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[11px] text-left text-white top-[158px] whitespace-nowrap" data-node-id="178:2205">
          HRV 68
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[62px] not-italic text-[#ffffffd9] text-[11px] text-left top-[158px] whitespace-nowrap" data-node-id="178:2206">
          +9% vs. 7d
        </p>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[180px] left-[201.5px] overflow-clip rounded-[24px] top-[300px] w-[177.5px]" data-node-id="178:2207" data-name="Strain">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="178:2208">
          Strain
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[163px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[17px] whitespace-nowrap" data-node-id="178:2209">
          of target
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[#151515] text-[52px] top-[35px] tracking-[-1.56px] whitespace-nowrap" data-node-id="178:2210">
          12
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[72px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[72px] whitespace-nowrap" data-node-id="178:2211">
          %
        </p>
        <div className="absolute border-4 border-[#ff633447] border-solid h-[52px] left-[16px] rounded-[16px] top-[112px] w-[146px]" data-node-id="178:2212" data-name="Optimal range">
          <div className="absolute bg-[var(--strain,#ff6334)] h-[4px] left-[16px] rounded-[2px] top-[-4px] w-[34px]" data-node-id="178:2213" data-name="Rectangle" />
          <div className="absolute left-[44px] size-[12px] top-[-8px]" data-node-id="178:2214" data-name="Dot">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[39px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[7px] whitespace-nowrap" data-node-id="178:2215">
            64 – 91%
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[34px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[27px] whitespace-nowrap" data-node-id="178:2216">
            OPTIMAL RANGE
          </p>
        </div>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[206px] left-[14px] overflow-clip rounded-[24px] top-[490px] w-[365px]" data-node-id="178:2217" data-name="Sleep">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="178:2218">
          Sleep
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[348px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-right top-[16px] whitespace-nowrap" data-node-id="178:2219">
          Bed by 22:50
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[#151515] text-[44px] text-left top-[37px] tracking-[-1.32px] whitespace-nowrap" data-node-id="178:2220">
          91
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[70px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[66px] whitespace-nowrap" data-node-id="178:2221">
          %
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[95px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-left top-[66px] whitespace-nowrap" data-node-id="178:2222">
          7h 32m
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[97px] whitespace-nowrap" data-node-id="178:2223">
          Awake
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[118px] whitespace-nowrap" data-node-id="178:2224">
          REM
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[139px] whitespace-nowrap" data-node-id="178:2225">
          Light
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[160px] whitespace-nowrap" data-node-id="178:2226">
          Deep
        </p>
        <div className="absolute h-[90px] left-[62px] top-[94px] w-[284px]" data-node-id="178:2227" data-name="Sleep stages">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgSleepStages} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[62px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[186px] whitespace-nowrap" data-node-id="178:2260">
          23:38
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[190px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[186px] whitespace-nowrap" data-node-id="178:2261">
          03:00
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[321px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[186px] whitespace-nowrap" data-node-id="178:2262">
          07:10
        </p>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[150px] left-[14px] overflow-clip rounded-[24px] top-[706px] w-[365px]" data-node-id="178:2263" data-name="My Focus">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="178:2264">
          My Focus
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[35px] whitespace-nowrap" data-node-id="178:2265">
          Based on your goals
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[8px] overflow-clip rounded-[16px] top-[58px] w-[349px]" data-node-id="178:2266" data-name="HRV">
          <div className="absolute left-[14px] size-[20px] top-[14px]" data-node-id="178:2267" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon7} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[46px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[15px] whitespace-nowrap" data-node-id="178:2269">
            HRV
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[234px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="178:2270">
            68
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[258px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[18px] whitespace-nowrap" data-node-id="178:2271">
            ms
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[280px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="178:2272">
            +9%
          </p>
          <div className="absolute left-[320px] size-[20px] top-[14px]" data-node-id="178:2273" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
          </div>
        </div>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[58px] left-[14px] overflow-clip rounded-[20px] top-[232px] w-[365px]" data-node-id="178:2299" data-name="Journal prompt">
        <div className="absolute bg-[#d1fa3880] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="178:2300" data-name="Icon tile">
          <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="178:2301" data-name="Icon/note">
            <div className="absolute inset-[15.06%_15.06%_20%_20%]" data-node-id="178:2302" data-name="Group">
              <div className="absolute inset-[-6.16%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-left top-[11px] whitespace-nowrap" data-node-id="178:2305">
          How was yesterday?
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[31px] whitespace-nowrap" data-node-id="178:2306">
          Journal · takes a few seconds
        </p>
        <div className="absolute left-[335px] overflow-clip size-[20px] top-[19px]" data-node-id="178:2307" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="178:2308" data-name="Group">
            <div className="absolute inset-[-6.67%_-13.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </a>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="178:2275" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="178:2276" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="178:2277" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="178:2278" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="178:2279" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}
