const assetPathPrefix = "https://www.figma.com/api/mcp/asset/f5fdd6d6-32f5-426a-a4c0-4efcee1a3144";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgGroup1 = `${assetPathPrefix}/ba4f0f73069a6f5a.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup2 = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgGroup3 = `${assetPathPrefix}/e00607d2ab821aad.svg`;
const imgGroup4 = `${assetPathPrefix}/27c7999b37d1fda2.svg`;
const imgGroup5 = `${assetPathPrefix}/79e6acaa48aef761.svg`;

type CircleButtonProps = {
  className?: string;
  icon?: "Close" | "More";
};

function CircleButton({ className, icon = "Close" }: CircleButtonProps) {
  const isMore = icon === "More";
  return (
    <div className={className || "relative size-[40px]"} id={isMore ? "node-131_642" : "node-131_637"}>
      <div className="absolute left-0 size-[40px] top-0" id={isMore ? "node-131_643" : "node-131_638"} data-name="Glass">
        <div className="absolute inset-[-40%_-60%_-80%_-60%]">
          <img alt="" className="block max-w-none size-full" src={imgGlass} />
        </div>
      </div>
      {icon === "Close" && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:639" data-name="Icon/x">
          <div className="absolute inset-1/4" data-node-id="131:640" data-name="Group">
            <div className="absolute inset-[-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
      )}
      {isMore && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:644" data-name="Icon/more">
          <div className="absolute inset-[47%_22%]" data-node-id="131:645" data-name="Group">
            <div className="absolute inset-[-66.67%_-7.14%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

export default function MuscleGroupsLoading() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="144:2372" data-name="Muscle groups · Loading">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="144:2373" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="144:2374">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="144:2375" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="144:2376" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[196.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="144:2383">
        Muscle groups
      </p>
      <CircleButton className="absolute left-[337px] size-[40px] top-[54px]" icon="More" />
      <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[16px] overflow-clip rounded-[18px] top-[104px] w-[361px]" data-node-id="144:2385" data-name="Segmented">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[48px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[10px] whitespace-nowrap" data-node-id="144:2386">
          Muscular load
        </p>
        <div className="absolute bg-[var(--pure,white)] h-[30px] left-[180.5px] rounded-[15px] shadow-[0px_1px_4px_0px_#14141f1a] top-[3px] w-[177.5px]" data-node-id="144:2387" data-name="Active" />
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[325px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-right top-[10px] whitespace-nowrap" data-node-id="144:2388">
          Muscle freshness
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[32px] left-[16px] overflow-clip rounded-[16px] top-[526px] w-[44px]" data-node-id="144:2488" data-name="Chip All">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[14px] rounded-[5px] top-[11px] w-[24px]" data-node-id="144:2551" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[32px] left-[68px] overflow-clip rounded-[16px] top-[526px] w-[73px]" data-node-id="144:2490" data-name="Chip Fresh">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[24px] rounded-[5px] top-[11px] w-[30px]" data-node-id="144:2552" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[32px] left-[149px] overflow-clip rounded-[16px] top-[526px] w-[108px]" data-node-id="144:2493" data-name="Chip Recovering">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[24px] rounded-[5px] top-[11px] w-[60px]" data-node-id="144:2553" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[32px] left-[265px] overflow-clip rounded-[16px] top-[526px] w-[85px]" data-node-id="144:2496" data-name="Chip Loaded">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[24px] rounded-[5px] top-[11px] w-[40px]" data-node-id="144:2554" data-name="Skeleton" />
      </div>
      <div className="absolute left-[22px] overflow-clip size-[20px] top-[576px]" data-node-id="144:2499" data-name="Icon/left">
        <div className="absolute inset-[20%_40%_20%_30%]" data-node-id="144:2500" data-name="Group">
          <div className="absolute inset-[-6.67%_-13.33%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup2} />
          </div>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[36px] left-[56px] overflow-clip rounded-[18px] top-[568px] w-[241px]" data-node-id="144:2502" data-name="Date">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[74px] rounded-[5px] top-[12px] w-[80px]" data-node-id="144:2555" data-name="Skeleton" />
      </div>
      <div className="absolute left-[309px] overflow-clip size-[20px] top-[576px]" data-node-id="144:2504" data-name="Icon/calendar">
        <div className="absolute inset-[15%_17.5%_17.5%_17.5%]" data-node-id="144:2505" data-name="Group">
          <div className="absolute inset-[-5.93%_-6.15%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup3} />
          </div>
        </div>
      </div>
      <div className="absolute left-[351px] overflow-clip size-[20px] top-[576px]" data-node-id="144:2508" data-name="Icon/right">
        <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="144:2509" data-name="Group">
          <div className="absolute inset-[-6.67%_-13.33%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup4} />
          </div>
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[622px] whitespace-nowrap" data-node-id="144:2511">
        All muscles
      </p>
      <div className="absolute left-[351px] overflow-clip size-[20px] top-[621px]" data-node-id="144:2512" data-name="Icon/sort">
        <div className="absolute inset-[20%_17.5%]" data-node-id="144:2513" data-name="Group">
          <div className="absolute inset-[-6.67%_-6.15%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup5} />
          </div>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[220px] left-[14px] overflow-clip rounded-[24px] top-[650px] w-[365px]" data-node-id="144:2515" data-name="Muscle list">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] rounded-[6px] size-[12px] top-[24px]" data-node-id="144:2556" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[42px] rounded-[5.5px] top-[15px] w-[40px]" data-node-id="144:2557" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[42px] rounded-[4.5px] top-[35px] w-[125px]" data-node-id="144:2558" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[245px] rounded-[10px] top-[20px] w-[102px]" data-node-id="144:2559" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] rounded-[6px] size-[12px] top-[84px]" data-node-id="144:2560" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[42px] rounded-[5.5px] top-[75px] w-[37px]" data-node-id="144:2561" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[42px] rounded-[4.5px] top-[95px] w-[111px]" data-node-id="144:2562" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[245px] rounded-[10px] top-[80px] w-[102px]" data-node-id="144:2563" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] rounded-[6px] size-[12px] top-[144px]" data-node-id="144:2564" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[42px] rounded-[5.5px] top-[135px] w-[24px]" data-node-id="144:2565" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[42px] rounded-[4.5px] top-[155px] w-[138px]" data-node-id="144:2566" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[245px] rounded-[10px] top-[140px] w-[102px]" data-node-id="144:2567" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="144:2537" data-name="Home indicator" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[360px] left-[34px] rounded-[24px] top-[152px] w-[150px]" data-node-id="144:2549" data-name="Skeleton" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[360px] left-[209px] rounded-[24px] top-[152px] w-[150px]" data-node-id="144:2550" data-name="Skeleton" />
    </div>
  );
}