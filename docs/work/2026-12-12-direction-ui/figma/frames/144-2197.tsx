const assetPathPrefix = "https://www.figma.com/api/mcp/asset/7d46cade-3407-41e4-bf71-ba9052e30116";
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

export default function SelectActivityLoading() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="144:2197" data-name="Select activity · Loading">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="144:2198" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="144:2199">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="144:2200" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="144:2201" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[196.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="144:2208">
        Select activity
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[36px] left-[16px] overflow-clip rounded-[18px] top-[104px] w-[83px]" data-node-id="144:2209" data-name="Chip Running">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[14px] rounded-[5px] top-[13px] w-[47px]" data-node-id="144:2334" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[36px] left-[107px] overflow-clip rounded-[18px] top-[104px] w-[81px]" data-node-id="144:2211" data-name="Chip Walking">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[14px] rounded-[5px] top-[13px] w-[45px]" data-node-id="144:2335" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[36px] left-[196px] overflow-clip rounded-[18px] top-[104px] w-[78px]" data-node-id="144:2213" data-name="Chip Cycling">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[14px] rounded-[5px] top-[13px] w-[43px]" data-node-id="144:2336" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[36px] left-[282px] overflow-clip rounded-[18px] top-[104px] w-[87px]" data-node-id="144:2215" data-name="Chip Strength">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[14px] rounded-[5px] top-[13px] w-[50px]" data-node-id="144:2337" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[36px] left-[377px] overflow-clip rounded-[18px] top-[104px] w-[98px]" data-node-id="144:2217" data-name="Chip Swimming">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[14px] rounded-[5px] top-[13px] w-[60px]" data-node-id="144:2338" data-name="Skeleton" />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[158px] whitespace-nowrap" data-node-id="144:2219">
        Most frequent
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[156px] left-[14px] overflow-clip rounded-[24px] top-[182px] w-[365px]" data-node-id="144:2220" data-name="Most frequent">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[10px]" data-node-id="144:2339" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[21px] w-[103px]" data-node-id="144:2340" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[18px]" data-node-id="144:2341" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[62px]" data-node-id="144:2342" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[73px] w-[74px]" data-node-id="144:2343" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[70px]" data-node-id="144:2344" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[114px]" data-node-id="144:2345" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[125px] w-[82px]" data-node-id="144:2346" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[122px]" data-node-id="144:2347" data-name="Skeleton" />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[358px] whitespace-nowrap" data-node-id="144:2249">
        Running
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[156px] left-[14px] overflow-clip rounded-[24px] top-[382px] w-[365px]" data-node-id="144:2250" data-name="Running">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[10px]" data-node-id="144:2348" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[21px] w-[63px]" data-node-id="144:2349" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[18px]" data-node-id="144:2350" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[62px]" data-node-id="144:2351" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[73px] w-[50px]" data-node-id="144:2352" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[70px]" data-node-id="144:2353" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[114px]" data-node-id="144:2354" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[125px] w-[58px]" data-node-id="144:2355" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[122px]" data-node-id="144:2356" data-name="Skeleton" />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[558px] whitespace-nowrap" data-node-id="144:2279">
        Cycling
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[104px] left-[14px] overflow-clip rounded-[24px] top-[582px] w-[365px]" data-node-id="144:2280" data-name="Cycling">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[10px]" data-node-id="144:2357" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[21px] w-[77px]" data-node-id="144:2358" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[18px]" data-node-id="144:2359" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[62px]" data-node-id="144:2360" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[73px] w-[66px]" data-node-id="144:2361" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[70px]" data-node-id="144:2362" data-name="Skeleton" />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[706px] whitespace-nowrap" data-node-id="144:2302">
        Walking
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[104px] left-[14px] overflow-clip rounded-[24px] top-[730px] w-[365px]" data-node-id="144:2303" data-name="Walking">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[10px]" data-node-id="144:2363" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[21px] w-[71px]" data-node-id="144:2364" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[18px]" data-node-id="144:2365" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[62px]" data-node-id="144:2366" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[73px] w-[27px]" data-node-id="144:2367" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[70px]" data-node-id="144:2368" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[52px] left-[16px] overflow-clip rounded-[26px] top-[772px] w-[361px]" data-node-id="144:2322" data-name="Search">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] rounded-[10px] size-[20px] top-[16px]" data-node-id="144:2369" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[48px] rounded-[5.5px] top-[21px] w-[99px]" data-node-id="144:2370" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="144:2328" data-name="Home indicator" />
    </div>
  );
}