const assetPathPrefix = "https://www.figma.com/api/mcp/asset/95d07fb4-dbea-4e81-a5bb-b4fc65100fef";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;

type CircleButtonProps = {
  className?: string;
  icon?: "Close";
};

function CircleButton({ className, icon = "Close" }: CircleButtonProps) {
  return (
    <div className={className || "relative size-[40px]"} data-node-id="131:637">
      <div className="absolute left-0 size-[40px] top-0" data-node-id="131:638" data-name="Glass">
        <div className="absolute inset-[-40%_-60%_-80%_-60%]">
          <img alt="" className="block max-w-none size-full" src={imgGlass} />
        </div>
      </div>
      <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:639" data-name="Icon/x">
        <div className="absolute inset-1/4" data-node-id="131:640" data-name="Group">
          <div className="absolute inset-[-8%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup} />
          </div>
        </div>
      </div>
    </div>
  );
}

export default function ProfileLoading() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="144:2569" data-name="Profile · Loading">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="144:2570" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="144:2571">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="144:2572" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="144:2573" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="144:2580">
        Profile
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[84px] left-[14px] overflow-clip rounded-[24px] top-[104px] w-[365px]" data-node-id="144:2581" data-name="Identity">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[16px] rounded-[12px] size-[52px] top-[16px]" data-node-id="144:2694" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[31px] rounded-[5.5px] top-[36px] w-[24px]" data-node-id="144:2695" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[82px] rounded-[6px] top-[23px] w-[47px]" data-node-id="144:2696" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[94px] rounded-[4.5px] top-[49px] w-[175px]" data-node-id="144:2697" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[198px] w-[365px]" data-node-id="144:2587" data-name="RYFT Plus">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[22px] left-[16px] rounded-[11px] top-[15px] w-[44px]" data-node-id="144:2698" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[70px] rounded-[5.5px] top-[21px] w-[63px]" data-node-id="144:2699" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[16px] rounded-[4.5px] top-[49px] w-[174px]" data-node-id="144:2700" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[333px] rounded-[10px] size-[20px] top-[28px]" data-node-id="144:2701" data-name="Skeleton" />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[292px] whitespace-nowrap" data-node-id="144:2595">
        You
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[104px] left-[14px] overflow-clip rounded-[24px] top-[316px] w-[365px]" data-node-id="144:2596" data-name="You">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[10px]" data-node-id="144:2702" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[21px] w-[119px]" data-node-id="144:2703" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[18px]" data-node-id="144:2704" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[62px]" data-node-id="144:2705" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[73px] w-[28px]" data-node-id="144:2706" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[70px]" data-node-id="144:2707" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[291px] rounded-[5px] top-[73px] w-[32px]" data-node-id="144:2708" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[52px] left-0 rounded-[12px] top-0 w-[365px]" data-node-id="144:2709" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[52px] left-0 rounded-[12px] top-[52px] w-[365px]" data-node-id="144:2710" data-name="Skeleton" />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[438px] whitespace-nowrap" data-node-id="144:2619">
        General
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[312px] left-[14px] overflow-clip rounded-[24px] top-[462px] w-[365px]" data-node-id="144:2620" data-name="General">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[10px]" data-node-id="144:2711" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[21px] w-[51px]" data-node-id="144:2712" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[18px]" data-node-id="144:2713" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[62px]" data-node-id="144:2714" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[73px] w-[78px]" data-node-id="144:2715" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[70px]" data-node-id="144:2716" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[310px] rounded-[5px] top-[73px] w-[24px]" data-node-id="144:2717" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[114px]" data-node-id="144:2718" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[125px] w-[105px]" data-node-id="144:2719" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[122px]" data-node-id="144:2720" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[286px] rounded-[5px] top-[125px] w-[37px]" data-node-id="144:2721" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[166px]" data-node-id="144:2722" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[177px] w-[49px]" data-node-id="144:2723" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[174px]" data-node-id="144:2724" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[218px]" data-node-id="144:2725" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[229px] w-[46px]" data-node-id="144:2726" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[226px]" data-node-id="144:2727" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[270px]" data-node-id="144:2728" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[281px] w-[112px]" data-node-id="144:2729" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[278px]" data-node-id="144:2730" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[240px] rounded-[5px] top-[281px] w-[76px]" data-node-id="144:2731" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[52px] left-0 rounded-[12px] top-0 w-[365px]" data-node-id="144:2732" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[52px] left-0 rounded-[12px] top-[52px] w-[365px]" data-node-id="144:2733" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[52px] left-0 rounded-[12px] top-[104px] w-[365px]" data-node-id="144:2734" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[52px] left-0 rounded-[12px] top-[156px] w-[365px]" data-node-id="144:2735" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[52px] left-0 rounded-[12px] top-[208px] w-[365px]" data-node-id="144:2736" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[52px] left-0 rounded-[12px] top-[260px] w-[365px]" data-node-id="144:2737" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="144:2687" data-name="Home indicator" />
    </div>
  );
}