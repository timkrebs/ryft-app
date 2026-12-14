const assetPathPrefix = "https://www.figma.com/api/mcp/asset/4e396db3-975a-4bd0-86d4-91f09af39b80";
const imgIcon = `${assetPathPrefix}/458e8711a51e9b49.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgAvatar = `${assetPathPrefix}/6d6758ea97812253.svg`;
const imgGroup = `${assetPathPrefix}/66bc3ed41074ff9b.svg`;
const imgIcon5 = `${assetPathPrefix}/e15b4c8113a9c517.svg`;
const imgLight1 = `${assetPathPrefix}/5830c05c8efbe9dc.svg`;
const imgLight2 = `${assetPathPrefix}/563362e6404a4b8c.svg`;
const imgLight3 = `${assetPathPrefix}/9bae8168ca2a030a.svg`;
const imgDot = `${assetPathPrefix}/d1522ee431e50023.svg`;
const imgSleepStages = `${assetPathPrefix}/079a331ed887681d.svg`;
const imgIcon6 = `${assetPathPrefix}/a72270838abe99a0.svg`;
const imgStatusDot = `${assetPathPrefix}/695ee80894f5fe94.svg`;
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

export default function TodaySyncError() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="144:3102" data-name="Today · Sync error">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="144:3103" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="144:3104">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="144:3105" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="144:3106" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="144:3112">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="144:3113" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="144:3114">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="144:3115">
        Couldn’t update · data from 07:12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="144:3116">
        Today
      </p>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[58px] left-[14px] overflow-clip rounded-[20px] top-[164px] w-[365px]" data-node-id="144:3118" data-name="Error banner">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="144:3119" data-name="Icon tile">
          <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="144:3246" data-name="Icon/info">
            <div className="absolute inset-[15%]" data-node-id="144:3247" data-name="Group">
              <div className="absolute inset-[-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-left top-[11px] whitespace-nowrap" data-node-id="144:3122">
          Couldn’t update
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[31px] whitespace-nowrap" data-node-id="144:3123">
          Showing your last sync. Tap to try again.
        </p>
        <div className="absolute left-[335px] size-[20px] top-[19px]" data-node-id="144:3124" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon5} />
        </div>
      </a>
      <a className="absolute bg-[var(--recovery,#24a567)] block cursor-pointer h-[180px] left-[14px] overflow-clip rounded-[24px] top-[232px] w-[177.5px]" data-node-id="144:3126" data-name="Recovery">
        <div className="absolute h-[170px] left-[-60px] top-[-60px] w-[190px]" data-node-id="144:3127" data-name="Light">
          <div className="absolute inset-[-27.06%_-24.21%]">
            <img alt="" className="block max-w-none size-full" src={imgLight1} />
          </div>
        </div>
        <div className="absolute h-[160px] left-[60px] top-[80px] w-[190px]" data-node-id="144:3128" data-name="Light">
          <div className="absolute inset-[-28.75%_-24.21%]">
            <img alt="" className="block max-w-none size-full" src={imgLight2} />
          </div>
        </div>
        <div className="absolute h-[80px] left-[120px] top-[140px] w-[90px]" data-node-id="144:3129" data-name="Light">
          <div className="absolute inset-[-37.5%_-33.33%]">
            <img alt="" className="block max-w-none size-full" src={imgLight3} />
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-left text-white top-[14px] whitespace-nowrap" data-node-id="144:3130">
          Recovery
        </p>
        <div className="absolute bg-[#ffffff42] content-stretch flex items-center left-[124px] overflow-clip px-[8px] py-[4px] rounded-[99px] top-[12px]" data-node-id="144:3131" data-name="Chip High">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[10px] text-center text-white whitespace-nowrap" data-node-id="144:3132">
            High
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[52px] text-left text-white top-[35px] tracking-[-1.56px] whitespace-nowrap" data-node-id="144:3133">
          82
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[81px] not-italic text-[15px] text-left text-white top-[72px] whitespace-nowrap" data-node-id="144:3134">
          %
        </p>
        <div className="absolute h-[50px] left-[16px] overflow-clip top-[100px] w-[146px]" data-node-id="144:3135" data-name="HRV bars">
          <div className="absolute bg-[#ffffff80] h-[7.5px] left-0 rounded-[2.5px] top-[41.8px] w-[5px]" data-node-id="144:3136" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[12.4px] left-[10px] rounded-[2.5px] top-[36.9px] w-[5px]" data-node-id="144:3137" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[7.5px] left-[21px] rounded-[2.5px] top-[41.8px] w-[5px]" data-node-id="144:3138" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[17.3px] left-[31px] rounded-[2.5px] top-[32px] w-[5px]" data-node-id="144:3139" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[12.4px] left-[41px] rounded-[2.5px] top-[36.9px] w-[5px]" data-node-id="144:3140" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[22.2px] left-[51px] rounded-[2.5px] top-[27.1px] w-[5px]" data-node-id="144:3141" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[17.3px] left-[61px] rounded-[2.5px] top-[32px] w-[5px]" data-node-id="144:3142" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[12.4px] left-[72px] rounded-[2.5px] top-[36.9px] w-[5px]" data-node-id="144:3143" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[22.2px] left-[82px] rounded-[2.5px] top-[27.1px] w-[5px]" data-node-id="144:3144" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[27.1px] left-[92px] rounded-[2.5px] top-[22.2px] w-[5px]" data-node-id="144:3145" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[22.2px] left-[102px] rounded-[2.5px] top-[27.1px] w-[5px]" data-node-id="144:3146" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[32px] left-[112px] rounded-[2.5px] top-[17.3px] w-[5px]" data-node-id="144:3147" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[27.1px] left-[123px] rounded-[2.5px] top-[22.2px] w-[5px]" data-node-id="144:3148" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[41.8px] left-[133px] rounded-[2.5px] top-[7.5px] w-[5px]" data-node-id="144:3149" data-name="Bar" />
          <div className="absolute bg-[#ffffff80] h-[46.7px] left-[143px] rounded-[2.5px] top-[2.6px] w-[5px]" data-node-id="144:3150" data-name="Bar" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[11px] text-left text-white top-[158px] whitespace-nowrap" data-node-id="144:3151">
          HRV 68
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[62px] not-italic text-[#ffffffd9] text-[11px] text-left top-[158px] whitespace-nowrap" data-node-id="144:3152">
          +9% vs. 7d
        </p>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[180px] left-[201.5px] overflow-clip rounded-[24px] top-[232px] w-[177.5px]" data-node-id="144:3153" data-name="Strain">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="144:3154">
          Strain
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[163px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[17px] whitespace-nowrap" data-node-id="144:3155">
          of target
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[#151515] text-[52px] top-[35px] tracking-[-1.56px] whitespace-nowrap" data-node-id="144:3156">
          12
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[72px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[72px] whitespace-nowrap" data-node-id="144:3157">
          %
        </p>
        <div className="absolute border-4 border-[#ff633447] border-solid h-[52px] left-[16px] rounded-[16px] top-[112px] w-[146px]" data-node-id="144:3158" data-name="Optimal range">
          <div className="absolute bg-[var(--strain,#ff6334)] h-[4px] left-[16px] rounded-[2px] top-[-4px] w-[34px]" data-node-id="144:3159" data-name="Rectangle" />
          <div className="absolute left-[44px] size-[12px] top-[-8px]" data-node-id="144:3160" data-name="Dot">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[39px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[7px] whitespace-nowrap" data-node-id="144:3161">
            64 – 91%
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[34px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[27px] whitespace-nowrap" data-node-id="144:3162">
            OPTIMAL RANGE
          </p>
        </div>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[206px] left-[14px] overflow-clip rounded-[24px] top-[422px] w-[365px]" data-node-id="144:3163" data-name="Sleep">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="144:3164">
          Sleep
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[348px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-right top-[16px] whitespace-nowrap" data-node-id="144:3165">
          Bed by 22:50
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[#151515] text-[44px] text-left top-[37px] tracking-[-1.32px] whitespace-nowrap" data-node-id="144:3166">
          91
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[70px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[66px] whitespace-nowrap" data-node-id="144:3167">
          %
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[95px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-left top-[66px] whitespace-nowrap" data-node-id="144:3168">
          7h 32m
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[97px] whitespace-nowrap" data-node-id="144:3169">
          Awake
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[118px] whitespace-nowrap" data-node-id="144:3170">
          REM
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[139px] whitespace-nowrap" data-node-id="144:3171">
          Light
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] text-left top-[160px] whitespace-nowrap" data-node-id="144:3172">
          Deep
        </p>
        <div className="absolute h-[90px] left-[62px] top-[94px] w-[284px]" data-node-id="144:3173" data-name="Sleep stages">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgSleepStages} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[62px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[186px] whitespace-nowrap" data-node-id="144:3206">
          23:38
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[190px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[186px] whitespace-nowrap" data-node-id="144:3207">
          03:00
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[321px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[186px] whitespace-nowrap" data-node-id="144:3208">
          07:10
        </p>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[150px] left-[14px] overflow-clip rounded-[24px] top-[638px] w-[365px]" data-node-id="144:3209" data-name="My Focus">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="144:3210">
          My Focus
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[35px] whitespace-nowrap" data-node-id="144:3211">
          Based on your goals
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[8px] overflow-clip rounded-[16px] top-[58px] w-[349px]" data-node-id="144:3212" data-name="HRV">
          <div className="absolute left-[14px] size-[20px] top-[14px]" data-node-id="144:3213" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[46px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[15px] whitespace-nowrap" data-node-id="144:3215">
            HRV
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[234px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="144:3216">
            68
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[258px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[18px] whitespace-nowrap" data-node-id="144:3217">
            ms
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[280px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="144:3218">
            +9%
          </p>
          <div className="absolute left-[320px] size-[20px] top-[14px]" data-node-id="144:3219" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon5} />
          </div>
        </div>
      </div>
      <div className="absolute left-[24px] size-[7px] top-[105px]" data-node-id="144:3245" data-name="Status dot">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatusDot} />
      </div>
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="144:3615" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="144:3617" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="144:3619" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="144:3621" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="144:3623" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}