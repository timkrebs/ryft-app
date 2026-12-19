const assetPathPrefix = "https://www.figma.com/api/mcp/asset/d8d30f08-4e8e-4c76-a311-44c61b21c814";
const imgIcon = `${assetPathPrefix}/458e8711a51e9b49.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgAvatar = `${assetPathPrefix}/6d6758ea97812253.svg`;
const imgGroup = `${assetPathPrefix}/8cc0c1051a35f730.svg`;
const imgDot = `${assetPathPrefix}/d1522ee431e50023.svg`;
const imgIcon5 = `${assetPathPrefix}/a72270838abe99a0.svg`;
const imgIcon6 = `${assetPathPrefix}/e15b4c8113a9c517.svg`;
const imgHitQuickAdd = `${assetPathPrefix}/80282225fa1335d1.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;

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

export default function TodayNoNightAfterCheckIn() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="238:2528" data-name="Today · No night · After check-in">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="238:2529" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="238:2530">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="238:2531" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="238:2532">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="238:2533">
        Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="238:2534">
        Today
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[58px] left-[14px] overflow-clip rounded-[20px] top-[164px] w-[365px]" data-node-id="238:2611" data-name="Banner">
        <div className="absolute bg-[#24a56729] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="238:2612" data-name="Icon tile">
          <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="238:2613" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="238:2614" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="238:2616">
          Check-in saved
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[31px] whitespace-nowrap" data-node-id="238:2617">
          Your estimate uses it until tomorrow morning.
        </p>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[180px] left-[14px] overflow-clip rounded-[24px] top-[232px] w-[177.5px]" data-node-id="238:2546" data-name="Recovery">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="238:2547">
          Recovery
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[108px] overflow-clip rounded-[10px] top-[13px] w-[58px]" data-node-id="238:2618" data-name="Tag Estimate">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[29px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-center top-[4px] whitespace-nowrap" data-node-id="238:2619">
            Estimate
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[52px] text-[color:var(--carbon,#151515)] text-left top-[35px] tracking-[-1.56px] whitespace-nowrap" data-node-id="238:2620">
          68
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-left top-[102px] whitespace-nowrap" data-node-id="238:2621">
          Range 61 – 75
        </p>
        <div className="absolute content-stretch flex flex-col items-start left-[16px] top-[126px] w-[146px]" data-node-id="238:2622" data-name="Why">
          <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[normal] not-italic relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] text-left w-full" data-node-id="238:2623">
            From your check-in, last night and recent training.
          </p>
        </div>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[180px] left-[201.5px] overflow-clip rounded-[24px] top-[232px] w-[177.5px]" data-node-id="238:2551" data-name="Strain">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="238:2552">
          Strain
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[163px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[17px] whitespace-nowrap" data-node-id="238:2553">
          of target
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[#151515] text-[52px] top-[35px] tracking-[-1.56px] whitespace-nowrap" data-node-id="238:2554">
          12
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[72px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[72px] whitespace-nowrap" data-node-id="238:2555">
          %
        </p>
        <div className="absolute border-4 border-[#ff633447] border-solid h-[52px] left-[16px] rounded-[16px] top-[112px] w-[146px]" data-node-id="238:2556" data-name="Optimal range">
          <div className="absolute bg-[var(--strain,#ff6334)] h-[4px] left-[16px] rounded-[2px] top-[-4px] w-[34px]" data-node-id="238:2557" data-name="Rectangle" />
          <div className="absolute left-[44px] size-[12px] top-[-8px]" data-node-id="238:2558" data-name="Dot">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[39px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[7px] whitespace-nowrap" data-node-id="238:2559">
            64 – 91%
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[34px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[27px] whitespace-nowrap" data-node-id="238:2560">
            OPTIMAL RANGE
          </p>
        </div>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[96px] left-[14px] overflow-clip rounded-[24px] top-[422px] w-[365px]" data-node-id="238:2561" data-name="Sleep">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="238:2562">
          Sleep
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-left top-[52px] whitespace-nowrap" data-node-id="238:2563">
          No sleep recorded
        </p>
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[40px] left-[213px] overflow-clip rounded-[20px] top-[42px] w-[134px]" data-node-id="238:2564" data-name="Add sleep">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[67.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[12px] whitespace-nowrap" data-node-id="238:2565">
            Add sleep
          </p>
        </div>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[150px] left-[14px] overflow-clip rounded-[24px] top-[528px] w-[365px]" data-node-id="238:2566" data-name="My Focus">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="238:2567">
          My Focus
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[35px] whitespace-nowrap" data-node-id="238:2568">
          Based on your goals
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[8px] overflow-clip rounded-[16px] top-[58px] w-[349px]" data-node-id="238:2569" data-name="HRV">
          <div className="absolute left-[14px] size-[20px] top-[14px]" data-node-id="238:2570" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon5} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[46px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[15px] whitespace-nowrap" data-node-id="238:2572">
            HRV
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[234px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="238:2573">
            68
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[258px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[18px] whitespace-nowrap" data-node-id="238:2574">
            ms
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[280px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="238:2575">
            +9%
          </p>
          <div className="absolute left-[320px] size-[20px] top-[14px]" data-node-id="238:2576" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
          </div>
        </div>
      </div>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <div className="absolute bg-[#ffffff00] h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="238:2579" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="238:2580" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="238:2581" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="238:2582" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="238:2583" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="238:2584">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="238:2585" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="238:2586" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
    </div>
  );
}
