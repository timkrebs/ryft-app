const assetPathPrefix = "https://www.figma.com/api/mcp/asset/afdac345-d7c8-4a41-a032-60c008f3b717";
const imgIcon = `${assetPathPrefix}/f80c4bd617d3df0c.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgGroup1 = `${assetPathPrefix}/66bc3ed41074ff9b.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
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

type CircleButtonProps = {
  className?: string;
  icon?: "Back" | "Info";
};

function CircleButton({ className, icon = "Back" }: CircleButtonProps) {
  const isInfo = icon === "Info";
  return (
    <div className={className || "relative size-[40px]"} id={isInfo ? "node-131_665" : "node-131_632"}>
      <div className="absolute left-0 size-[40px] top-0" id={isInfo ? "node-131_666" : "node-131_633"} data-name="Glass">
        <div className="absolute inset-[-40%_-60%_-80%_-60%]">
          <img alt="" className="block max-w-none size-full" src={imgGlass} />
        </div>
      </div>
      {icon === "Back" && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:634" data-name="Icon/left">
          <div className="absolute inset-[20%_40%_20%_30%]" data-node-id="131:635" data-name="Group">
            <div className="absolute inset-[-6.67%_-13.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
      )}
      {isInfo && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:667" data-name="Icon/info">
          <div className="absolute inset-[15%]" data-node-id="131:668" data-name="Group">
            <div className="absolute inset-[-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

export default function RyftAgeLoading() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="144:2054" data-name="RYFT Age · Loading">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="144:2055" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="144:2056">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="144:2057" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="144:2058" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <CircleButton className="absolute left-[337px] size-[40px] top-[54px]" icon="Info" />
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="144:2066">
        Updating · last synced 07:12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="144:2067">
        RYFT Age
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[186px] left-[14px] overflow-clip rounded-[24px] top-[164px] w-[365px]" data-node-id="144:2068" data-name="RYFT Age">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[38px] left-[15px] rounded-[6px] top-[27px] w-[94px]" data-node-id="144:2169" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[131px] rounded-[5.5px] top-[50px] w-[34px]" data-node-id="144:2170" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[26px] left-[16px] rounded-[12px] top-[88px] w-[273px]" data-node-id="144:2171" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[18px] rounded-[10px] top-[128px] w-[329px]" data-node-id="144:2172" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[14px] left-[182px] rounded-[7px] top-[131px] w-[2px]" data-node-id="144:2173" data-name="Skeleton" />
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-center top-[360px] whitespace-nowrap" data-node-id="144:2082">
        Next update in 6 days
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[284px] left-[14px] overflow-clip rounded-[24px] top-[388px] w-[365px]" data-node-id="144:2083" data-name="What shapes it">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[18px] rounded-[5.5px] top-[18px] w-[93px]" data-node-id="144:2174" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[302px] rounded-[4.5px] top-[19px] w-[38px]" data-node-id="144:2175" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[58px]" data-node-id="144:2176" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[59px] w-[110px]" data-node-id="144:2177" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[58px] rounded-[4.5px] top-[79px] w-[37px]" data-node-id="144:2178" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[315px] rounded-[5.5px] top-[68px] w-[27px]" data-node-id="144:2179" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[118px]" data-node-id="144:2180" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[119px] w-[35px]" data-node-id="144:2181" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[58px] rounded-[4.5px] top-[139px] w-[94px]" data-node-id="144:2182" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[313px] rounded-[5.5px] top-[128px] w-[29px]" data-node-id="144:2183" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[178px]" data-node-id="144:2184" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[179px] w-[47px]" data-node-id="144:2185" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[58px] rounded-[4.5px] top-[199px] w-[71px]" data-node-id="144:2186" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[313px] rounded-[5.5px] top-[188px] w-[29px]" data-node-id="144:2187" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[238px]" data-node-id="144:2188" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[239px] w-[53px]" data-node-id="144:2189" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[58px] rounded-[4.5px] top-[259px] w-[64px]" data-node-id="144:2190" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[313px] rounded-[5.5px] top-[248px] w-[29px]" data-node-id="144:2191" data-name="Skeleton" />
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-center top-[684px] w-[313px]" data-node-id="144:2121">
        An estimate from your data, not a medical assessment.
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[52px] left-[14px] overflow-clip rounded-[24px] top-[712px] w-[365px]" data-node-id="144:2122" data-name="How it works">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[12px] size-[32px] top-[10px]" data-node-id="144:2192" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[58px] rounded-[5.5px] top-[21px] w-[132px]" data-node-id="144:2193" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[8px] size-[16px] top-[18px]" data-node-id="144:2194" data-name="Skeleton" />
      </div>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] left-[22px] rounded-[24px] size-[12px] top-[102px]" data-node-id="144:2195" data-name="Skeleton" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="144:3565" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="144:3567" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="144:3569" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="144:3571" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="144:3573" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}