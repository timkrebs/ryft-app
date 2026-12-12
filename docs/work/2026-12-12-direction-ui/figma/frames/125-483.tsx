const assetPathPrefix = "https://www.figma.com/api/mcp/asset/96fb763e-af1b-4658-9328-68264af79835";
const imgIcon = `${assetPathPrefix}/458e8711a51e9b49.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgAvatar = `${assetPathPrefix}/b8984ee6245baae3.svg`;
const imgIcon5 = `${assetPathPrefix}/72b43669e4b8a489.svg`;
const imgIcon6 = `${assetPathPrefix}/e15b4c8113a9c517.svg`;
const imgLight1 = `${assetPathPrefix}/5830c05c8efbe9dc.svg`;
const imgLight2 = `${assetPathPrefix}/563362e6404a4b8c.svg`;
const imgLight3 = `${assetPathPrefix}/9bae8168ca2a030a.svg`;
const imgHrvBars = `${assetPathPrefix}/fdaeb3822e3713b4.svg`;
const imgDot = `${assetPathPrefix}/d1522ee431e50023.svg`;
const imgSleepStages = `${assetPathPrefix}/079a331ed887681d.svg`;
const imgIcon7 = `${assetPathPrefix}/a72270838abe99a0.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgClose = `${assetPathPrefix}/08276091d3ee7ee2.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgGroup1 = `${assetPathPrefix}/43a73f5946e31862.svg`;
const imgSend = `${assetPathPrefix}/aaa687031daa8ef5.svg`;
const imgGroup2 = `${assetPathPrefix}/e2959f15b9bd1814.svg`;
const imgGroup3 = `${assetPathPrefix}/45c6e9ef006e2411.svg`;
const imgAddAgain = `${assetPathPrefix}/3fdf63344a964781.svg`;
const imgGroup4 = `${assetPathPrefix}/02d91a7831fca04d.svg`;
const imgGroup5 = `${assetPathPrefix}/2e55ecbaa7fdcaf5.svg`;
const imgIconBg = `${assetPathPrefix}/b7d263f12da02b7f.svg`;
const imgGroup6 = `${assetPathPrefix}/bc241eba10767c75.svg`;
const imgGroup7 = `${assetPathPrefix}/7f8062de305bce01.svg`;
const imgGroup8 = `${assetPathPrefix}/b013fbdef8cbe497.svg`;
const imgGroup9 = `${assetPathPrefix}/504fe269ffa76140.svg`;
const imgGroup10 = `${assetPathPrefix}/1b74cd690a28c108.svg`;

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

export default function QuickAdd() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="125:483" data-name="Quick Add">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="125:484" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="125:493">
        RYFT
      </p>
      <div className="absolute left-[335px] size-[38px] top-[58px]" data-node-id="125:494" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="125:495">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="125:496">
        Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="125:497">
        Today
      </p>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <div className="absolute bg-[var(--pure,white)] h-[58px] left-[14px] overflow-clip rounded-[20px] top-[164px] w-[365px]" data-node-id="125:516" data-name="Morning briefing">
        <div className="absolute bg-[#ff633421] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="125:517" data-name="Icon tile">
          <div className="absolute left-[9px] size-[20px] top-[9px]" data-node-id="125:518" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon5} />
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="125:520">
          Morning briefing
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[31px] whitespace-nowrap" data-node-id="125:521">
          Recovery is high. Great day for a workout.
        </p>
        <div className="absolute left-[335px] size-[20px] top-[19px]" data-node-id="125:522" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
        </div>
      </div>
      <div className="absolute bg-[var(--recovery,#24a567)] h-[180px] left-[14px] overflow-clip rounded-[24px] top-[232px] w-[177.5px]" data-node-id="125:524" data-name="Recovery">
        <div className="absolute h-[170px] left-[-60px] top-[-60px] w-[190px]" data-node-id="125:525" data-name="Light">
          <div className="absolute inset-[-27.06%_-24.21%]">
            <img alt="" className="block max-w-none size-full" src={imgLight1} />
          </div>
        </div>
        <div className="absolute h-[160px] left-[60px] top-[80px] w-[190px]" data-node-id="125:526" data-name="Light">
          <div className="absolute inset-[-28.75%_-24.21%]">
            <img alt="" className="block max-w-none size-full" src={imgLight2} />
          </div>
        </div>
        <div className="absolute h-[80px] left-[120px] top-[140px] w-[90px]" data-node-id="125:527" data-name="Light">
          <div className="absolute inset-[-37.5%_-33.33%]">
            <img alt="" className="block max-w-none size-full" src={imgLight3} />
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-white top-[14px] whitespace-nowrap" data-node-id="125:528">
          Recovery
        </p>
        <div className="absolute bg-[#ffffff42] content-stretch flex items-center left-[124px] overflow-clip px-[8px] py-[4px] rounded-[99px] top-[12px]" data-node-id="125:529" data-name="Chip High">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[10px] text-center text-white whitespace-nowrap" data-node-id="125:530">
            High
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[52px] text-white top-[35px] tracking-[-1.56px] whitespace-nowrap" data-node-id="125:531">
          82
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[81px] not-italic text-[15px] text-white top-[72px] whitespace-nowrap" data-node-id="125:532">
          %
        </p>
        <div className="absolute h-[50px] left-[16px] top-[100px] w-[146px]" data-node-id="125:533" data-name="HRV bars">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHrvBars} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[11px] text-white top-[158px] whitespace-nowrap" data-node-id="125:608">
          HRV 68
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[62px] not-italic text-[#ffffffd9] text-[11px] top-[158px] whitespace-nowrap" data-node-id="125:609">
          +9% vs. 7d
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[180px] left-[201.5px] overflow-clip rounded-[24px] top-[232px] w-[177.5px]" data-node-id="125:610" data-name="Strain">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="125:611">
          Strain
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[163px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[17px] whitespace-nowrap" data-node-id="125:612">
          of target
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[#151515] text-[52px] top-[35px] tracking-[-1.56px] whitespace-nowrap" data-node-id="125:613">
          12
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[72px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[72px] whitespace-nowrap" data-node-id="125:614">
          %
        </p>
        <div className="absolute border-4 border-[#ff633447] border-solid h-[52px] left-[16px] rounded-[16px] top-[112px] w-[146px]" data-node-id="125:615" data-name="Optimal range">
          <div className="absolute bg-[var(--strain,#ff6334)] h-[4px] left-[16px] rounded-[2px] top-[-4px] w-[34px]" data-node-id="125:616" data-name="Rectangle" />
          <div className="absolute left-[44px] size-[12px] top-[-8px]" data-node-id="125:617" data-name="Dot">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[39px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[7px] whitespace-nowrap" data-node-id="125:618">
            64 – 91%
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[34px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[27px] whitespace-nowrap" data-node-id="125:619">
            OPTIMAL RANGE
          </p>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[206px] left-[14px] overflow-clip rounded-[24px] top-[422px] w-[365px]" data-node-id="125:620" data-name="Sleep">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="125:621">
          Sleep
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[348px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-right top-[16px] whitespace-nowrap" data-node-id="125:622">
          Bed by 22:50
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[#151515] text-[44px] top-[37px] tracking-[-1.32px] whitespace-nowrap" data-node-id="125:623">
          91
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[70px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="125:624">
          %
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[95px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[66px] whitespace-nowrap" data-node-id="125:625">
          7h 32m
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[97px] whitespace-nowrap" data-node-id="125:626">
          Awake
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[118px] whitespace-nowrap" data-node-id="125:627">
          REM
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[139px] whitespace-nowrap" data-node-id="125:628">
          Light
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[160px] whitespace-nowrap" data-node-id="125:629">
          Deep
        </p>
        <div className="absolute h-[90px] left-[62px] top-[94px] w-[284px]" data-node-id="125:630" data-name="Sleep stages">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgSleepStages} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[62px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] top-[186px] whitespace-nowrap" data-node-id="125:663">
          23:38
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[190px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] top-[186px] whitespace-nowrap" data-node-id="125:664">
          03:00
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[321px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] top-[186px] whitespace-nowrap" data-node-id="125:665">
          07:10
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[150px] left-[14px] overflow-clip rounded-[24px] top-[638px] w-[365px]" data-node-id="125:666" data-name="My Focus">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="125:667">
          My Focus
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[35px] whitespace-nowrap" data-node-id="125:668">
          Based on your goals
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[8px] overflow-clip rounded-[16px] top-[58px] w-[349px]" data-node-id="125:669" data-name="HRV">
          <div className="absolute left-[14px] size-[20px] top-[14px]" data-node-id="125:670" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon7} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[46px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[15px] whitespace-nowrap" data-node-id="125:672">
            HRV
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[234px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="125:673">
            68
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[258px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[18px] whitespace-nowrap" data-node-id="125:674">
            ms
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[280px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="125:675">
            +9%
          </p>
          <div className="absolute left-[320px] size-[20px] top-[14px]" data-node-id="125:676" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
          </div>
        </div>
      </div>
      <a className="absolute bg-[#1515155c] block cursor-pointer h-[852px] left-0 top-0 w-[393px]" data-node-id="125:678" data-name="Dim" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="125:485">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="125:486" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="125:487" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute backdrop-blur-[15px] bg-[#f2f2f4f0] h-[562px] left-0 overflow-clip rounded-tl-[34px] rounded-tr-[34px] shadow-[0px_-10px_36px_0px_#14141f29] top-[290px] w-[393px]" data-node-id="125:679" data-name="Quick Add sheet">
        <div className="absolute bg-[#1515152e] h-[5px] left-[178.5px] rounded-[2.5px] top-[8px] w-[36px]" data-node-id="125:680" data-name="Grabber" />
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[24px] text-[color:var(--carbon,#151515)] top-[28px] tracking-[-0.36px] whitespace-nowrap" data-node-id="125:681">
          Quick Add
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[61px] whitespace-nowrap" data-node-id="125:682">
          Log a workout, a meal or a note
        </p>
        <a className="absolute block cursor-pointer left-[335px] size-[36px] top-[28px]" data-node-id="125:683" data-name="Close">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgClose} />
        </a>
        <div className="absolute left-[343px] overflow-clip size-[20px] top-[36px]" data-node-id="125:684" data-name="Icon x">
          <div className="absolute inset-1/4" data-node-id="125:685" data-name="Group">
            <div className="absolute inset-[-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--pure,white)] h-[54px] left-[16px] overflow-clip rounded-[27px] top-[94px] w-[361px]" data-node-id="125:687" data-name="AI log field">
          <div className="absolute left-[16px] overflow-clip size-[20px] top-[17px]" data-node-id="125:688" data-name="Icon sparkle">
            <div className="absolute inset-[15%_12.5%_17.5%_17.5%]" data-node-id="125:689" data-name="Group">
              <div className="absolute inset-[-5.93%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[46px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="125:692">
            Describe a meal or workout…
          </p>
          <div className="absolute left-[315px] size-[38px] top-[8px]" data-node-id="125:693" data-name="Send">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgSend} />
          </div>
          <div className="absolute left-[324px] overflow-clip size-[20px] top-[17px]" data-node-id="125:694" data-name="Icon up">
            <div className="absolute bottom-[20%] left-1/4 right-1/4 top-[20%]" data-node-id="125:695" data-name="Group">
              <div className="absolute inset-[-6.67%_-8%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup2} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[382px] whitespace-nowrap" data-node-id="125:737">
          Recent
        </p>
        <div className="absolute bg-[#ff633421] left-[16px] overflow-clip rounded-[12px] size-[40px] top-[410px]" data-node-id="125:738" data-name="Icon tile">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="125:739" data-name="Icon dumbbell">
            <div className="absolute inset-[30%_15%]" data-node-id="125:740" data-name="Group">
              <div className="absolute inset-[-10%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[68px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[412px] whitespace-nowrap" data-node-id="125:742">
          Strength · Upper Body
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[68px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[432px] whitespace-nowrap" data-node-id="125:743">
          55 min · RPE 7
        </p>
        <div className="absolute left-[341px] size-[36px] top-[412px]" data-node-id="125:744" data-name="Add again">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAddAgain} />
        </div>
        <div className="absolute left-[349px] overflow-clip size-[20px] top-[420px]" data-node-id="125:745" data-name="Icon plus">
          <div className="absolute inset-[20%]" data-node-id="125:746" data-name="Group">
            <div className="absolute inset-[-6.67%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup4} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[68px] top-[461px] w-[309px]" data-node-id="125:748" data-name="Hairline" />
        <div className="absolute bg-[var(--pure,white)] left-[16px] overflow-clip rounded-[12px] size-[40px] top-[472px]" data-node-id="125:749" data-name="Icon tile">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="125:750" data-name="Icon bowl">
            <div className="absolute inset-[20%_15%_15%_15%]" data-node-id="125:751" data-name="Group">
              <div className="absolute inset-[-6.15%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[68px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[474px] whitespace-nowrap" data-node-id="125:754">
          Greek yogurt, berries, oats
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[68px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[494px] whitespace-nowrap" data-node-id="125:755">
          Breakfast · 420 kcal
        </p>
        <div className="absolute left-[341px] size-[36px] top-[474px]" data-node-id="125:756" data-name="Add again">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAddAgain} />
        </div>
        <div className="absolute left-[349px] overflow-clip size-[20px] top-[482px]" data-node-id="125:757" data-name="Icon plus">
          <div className="absolute inset-[20%]" data-node-id="125:758" data-name="Group">
            <div className="absolute inset-[-6.67%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup4} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[549px] w-[134px]" data-node-id="125:760" data-name="Home indicator" />
        <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[96px] left-[16px] overflow-clip rounded-[22px] top-[162px] w-[113px]" data-node-id="131:500" data-name="Start workout">
          <div className="absolute left-[14px] size-[40px] top-[14px]" data-node-id="131:501" data-name="Icon bg">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIconBg} />
          </div>
          <div className="absolute left-[24px] overflow-clip size-[20px] top-[24px]" data-node-id="131:502" data-name="Icon/dumbbell">
            <div className="absolute inset-[30%_15%]" data-node-id="131:503" data-name="Group">
              <div className="absolute inset-[-10%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup6} />
              </div>
            </div>
          </div>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[57.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[66px] whitespace-nowrap" data-node-id="131:505">
            Start workout
          </p>
        </a>
        <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[96px] left-[140px] overflow-clip rounded-[22px] top-[162px] w-[113px]" data-node-id="131:506" data-name="Add activity">
          <div className="absolute left-[14px] size-[40px] top-[14px]" data-node-id="131:507" data-name="Icon bg">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIconBg} />
          </div>
          <div className="absolute left-[24px] overflow-clip size-[20px] top-[24px]" data-node-id="131:508" data-name="Icon/run">
            <div className="absolute inset-[12.5%_17.5%_10%_22.5%]" data-node-id="131:509" data-name="Group">
              <div className="absolute inset-[-5.16%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup7} />
              </div>
            </div>
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[66px] whitespace-nowrap" data-node-id="131:512">
            Add activity
          </p>
        </a>
        <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[96px] left-[264px] overflow-clip rounded-[22px] top-[162px] w-[113px]" data-node-id="131:513" data-name="Log meal">
          <div className="absolute left-[14px] size-[40px] top-[14px]" data-node-id="131:514" data-name="Icon bg">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIconBg} />
          </div>
          <div className="absolute left-[24px] overflow-clip size-[20px] top-[24px]" data-node-id="131:515" data-name="Icon/bowl">
            <div className="absolute inset-[20%_15%_15%_15%]" data-node-id="131:516" data-name="Group">
              <div className="absolute inset-[-6.15%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[66px] whitespace-nowrap" data-node-id="131:519">
            Log meal
          </p>
        </a>
        <div className="absolute bg-[var(--pure,white)] h-[96px] left-[16px] overflow-clip rounded-[22px] top-[268px] w-[113px]" data-node-id="131:520" data-name="Scan barcode">
          <div className="absolute left-[14px] size-[40px] top-[14px]" data-node-id="131:521" data-name="Icon bg">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIconBg} />
          </div>
          <div className="absolute left-[24px] overflow-clip size-[20px] top-[24px]" data-node-id="131:522" data-name="Icon/scan">
            <div className="absolute inset-[15%]" data-node-id="131:523" data-name="Group">
              <div className="absolute inset-[-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup8} />
              </div>
            </div>
          </div>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[57.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[66px] whitespace-nowrap" data-node-id="131:526">
            Scan barcode
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] h-[96px] left-[140px] overflow-clip rounded-[22px] top-[268px] w-[113px]" data-node-id="131:527" data-name="Journal">
          <div className="absolute left-[14px] size-[40px] top-[14px]" data-node-id="131:528" data-name="Icon bg">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIconBg} />
          </div>
          <div className="absolute left-[24px] overflow-clip size-[20px] top-[24px]" data-node-id="131:529" data-name="Icon/note">
            <div className="absolute inset-[15.06%_15.06%_20%_20%]" data-node-id="131:530" data-name="Group">
              <div className="absolute inset-[-6.16%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup9} />
              </div>
            </div>
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="131:533">
            Journal
          </p>
        </div>
        <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[96px] left-[264px] overflow-clip rounded-[22px] top-[268px] w-[113px]" data-node-id="131:534" data-name="Add sleep">
          <div className="absolute left-[14px] size-[40px] top-[14px]" data-node-id="131:535" data-name="Icon bg">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIconBg} />
          </div>
          <div className="absolute left-[24px] overflow-clip size-[20px] top-[24px]" data-node-id="131:536" data-name="Icon/moon">
            <div className="absolute inset-[20%_20%_15.46%_15.46%]" data-node-id="131:537" data-name="Group">
              <div className="absolute inset-[-6.2%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup10} />
              </div>
            </div>
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[66px] whitespace-nowrap" data-node-id="131:539">
            Add sleep
          </p>
        </a>
      </div>
    </div>
  );
}