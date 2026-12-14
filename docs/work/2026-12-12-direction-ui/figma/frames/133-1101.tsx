const assetPathPrefix = "https://www.figma.com/api/mcp/asset/b101c238-ea3f-43a1-a0a6-55037f0d65ea";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgGroup1 = `${assetPathPrefix}/ba4f0f73069a6f5a.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgBodyFront = `${assetPathPrefix}/eff35686b91095d8.svg`;
const imgBodyBack = `${assetPathPrefix}/0ac2359d19c7ab42.svg`;
const imgDot = `${assetPathPrefix}/d6e05d93c0868b6c.svg`;
const imgDot1 = `${assetPathPrefix}/4b60df487b3fc2cb.svg`;
const imgDot2 = `${assetPathPrefix}/270fcf3a03e7e763.svg`;
const imgGroup2 = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgGroup3 = `${assetPathPrefix}/e00607d2ab821aad.svg`;
const imgGroup4 = `${assetPathPrefix}/27c7999b37d1fda2.svg`;
const imgGroup5 = `${assetPathPrefix}/79e6acaa48aef761.svg`;
const imgState = `${assetPathPrefix}/a9e0a2ecb3ae87c9.svg`;
const imgState1 = `${assetPathPrefix}/366b75cee86b950a.svg`;
const imgState2 = `${assetPathPrefix}/05df2fae15e63a74.svg`;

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

export default function MuscleGroups() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="133:1101" data-name="Muscle groups">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="133:1102" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="133:1103">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="133:1104" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="133:1105" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[196.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="133:1117">
        Muscle groups
      </p>
      <CircleButton className="absolute left-[337px] size-[40px] top-[54px]" icon="More" />
      <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[16px] overflow-clip rounded-[18px] top-[104px] w-[361px]" data-node-id="133:1125" data-name="Segmented">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[48px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[10px] whitespace-nowrap" data-node-id="133:1126">
          Muscular load
        </p>
        <div className="absolute bg-[var(--pure,white)] h-[30px] left-[180.5px] rounded-[15px] shadow-[0px_1px_4px_0px_#14141f1a] top-[3px] w-[177.5px]" data-node-id="133:1127" data-name="Active" />
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[325px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-right top-[10px] whitespace-nowrap" data-node-id="133:1128">
          Muscle freshness
        </p>
      </div>
      <div className="absolute h-[360px] left-[34px] top-[152px] w-[150px]" data-node-id="133:1129" data-name="Body · front">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgBodyFront} />
      </div>
      <div className="absolute h-[360px] left-[209px] top-[152px] w-[150px]" data-node-id="133:1188" data-name="Body · back">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgBodyBack} />
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[32px] left-[16px] overflow-clip rounded-[16px] top-[526px] w-[44px]" data-node-id="133:1228" data-name="Chip All">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--pure,white)] text-center top-[8px] whitespace-nowrap" data-node-id="133:1229">
          All
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[32px] left-[68px] overflow-clip rounded-[16px] top-[526px] w-[73px]" data-node-id="133:1230" data-name="Chip Fresh">
        <div className="absolute left-[11px] size-[6px] top-[12px]" data-node-id="133:1231" data-name="Dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[23px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[7px] whitespace-nowrap" data-node-id="133:1232">
          Fresh
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[32px] left-[149px] overflow-clip rounded-[16px] top-[526px] w-[108px]" data-node-id="133:1233" data-name="Chip Recovering">
        <div className="absolute left-[11px] size-[6px] top-[12px]" data-node-id="133:1234" data-name="Dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot1} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[23px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[7px] whitespace-nowrap" data-node-id="133:1235">
          Recovering
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[32px] left-[265px] overflow-clip rounded-[16px] top-[526px] w-[85px]" data-node-id="133:1236" data-name="Chip Loaded">
        <div className="absolute left-[11px] size-[6px] top-[12px]" data-node-id="133:1237" data-name="Dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot2} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[23px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[7px] whitespace-nowrap" data-node-id="133:1238">
          Loaded
        </p>
      </div>
      <div className="absolute left-[22px] overflow-clip size-[20px] top-[576px]" data-node-id="133:1239" data-name="Icon/left">
        <div className="absolute inset-[20%_40%_20%_30%]" data-node-id="133:1240" data-name="Group">
          <div className="absolute inset-[-6.67%_-13.33%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup2} />
          </div>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[36px] left-[56px] overflow-clip rounded-[18px] top-[568px] w-[241px]" data-node-id="133:1242" data-name="Date">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[121px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="133:1243">
          Today, Dec 12
        </p>
      </div>
      <div className="absolute left-[309px] overflow-clip size-[20px] top-[576px]" data-node-id="133:1244" data-name="Icon/calendar">
        <div className="absolute inset-[15%_17.5%_17.5%_17.5%]" data-node-id="133:1245" data-name="Group">
          <div className="absolute inset-[-5.93%_-6.15%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup3} />
          </div>
        </div>
      </div>
      <div className="absolute left-[351px] overflow-clip size-[20px] top-[576px]" data-node-id="133:1248" data-name="Icon/right">
        <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="133:1249" data-name="Group">
          <div className="absolute inset-[-6.67%_-13.33%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup4} />
          </div>
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[622px] whitespace-nowrap" data-node-id="133:1251">
        All muscles
      </p>
      <div className="absolute left-[351px] overflow-clip size-[20px] top-[621px]" data-node-id="133:1252" data-name="Icon/sort">
        <div className="absolute inset-[20%_17.5%]" data-node-id="133:1253" data-name="Group">
          <div className="absolute inset-[-6.67%_-6.15%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup5} />
          </div>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[220px] left-[14px] overflow-clip rounded-[24px] top-[650px] w-[365px]" data-node-id="133:1255" data-name="Muscle list">
        <div className="absolute left-[18px] size-[12px] top-[24px]" data-node-id="133:1256" data-name="State">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgState} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="133:1257">
          Quads
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[42px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="133:1258">
          Loaded · 14 sets in 7 days
        </p>
        <div className="absolute h-[20px] left-[245px] top-[20px] w-[102px]" data-node-id="133:1259" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[102px]" data-node-id="133:1260" data-name="Track" />
          <div className="absolute bg-[var(--strain,#ff6334)] h-[6px] left-0 rounded-[3px] top-[7px] w-[87px]" data-node-id="133:1261" data-name="Value" />
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[42px] top-[59px] w-[305px]" data-node-id="133:1262" data-name="Hairline" />
        <div className="absolute left-[18px] size-[12px] top-[84px]" data-node-id="133:1263" data-name="State">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgState1} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[71px] whitespace-nowrap" data-node-id="133:1264">
          Chest
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[42px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[92px] whitespace-nowrap" data-node-id="133:1265">
          Fresh · 9 sets in 7 days
        </p>
        <div className="absolute h-[20px] left-[245px] top-[80px] w-[102px]" data-node-id="133:1266" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[102px]" data-node-id="133:1267" data-name="Track" />
          <div className="absolute bg-[var(--recovery,#24a567)] h-[6px] left-0 rounded-[3px] top-[7px] w-[77px]" data-node-id="133:1268" data-name="Value" />
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[42px] top-[119px] w-[305px]" data-node-id="133:1269" data-name="Hairline" />
        <div className="absolute left-[18px] size-[12px] top-[144px]" data-node-id="133:1270" data-name="State">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgState2} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[131px] whitespace-nowrap" data-node-id="133:1271">
          Abs
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[42px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[152px] whitespace-nowrap" data-node-id="133:1272">
          Recovering · 6 sets in 7 days
        </p>
        <div className="absolute h-[20px] left-[245px] top-[140px] w-[102px]" data-node-id="133:1273" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[102px]" data-node-id="133:1274" data-name="Track" />
          <div className="absolute bg-[var(--sleep,#7862e9)] h-[6px] left-0 rounded-[3px] top-[7px] w-[61px]" data-node-id="133:1275" data-name="Value" />
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[42px] top-[179px] w-[305px]" data-node-id="133:1276" data-name="Hairline" />
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="133:1277" data-name="Home indicator" />
    </div>
  );
}