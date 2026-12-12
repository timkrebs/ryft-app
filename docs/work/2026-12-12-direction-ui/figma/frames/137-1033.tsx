const assetPathPrefix = "https://www.figma.com/api/mcp/asset/35c92b09-9118-47ec-b736-0383b57ac477";
const imgIcon = `${assetPathPrefix}/458e8711a51e9b49.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgAvatar = `${assetPathPrefix}/6d6758ea97812253.svg`;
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

export default function TodayLoading() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="137:1033" data-name="Today · Loading">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="137:1034" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="137:1035">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="137:1036" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="137:1037" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="137:1043">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="137:1044" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="137:1045">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="137:1046">
        Updating · last synced 07:12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="137:1047">
        Today
      </p>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[58px] left-[14px] overflow-clip rounded-[20px] top-[164px] w-[365px]" data-node-id="137:1049" data-name="Morning briefing">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[10px] rounded-[12px] size-[38px] top-[10px]" data-node-id="137:1179" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[60px] rounded-[5px] top-[14px] w-[96px]" data-node-id="137:1180" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[60px] rounded-[4px] top-[34px] w-[185px]" data-node-id="137:1181" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[10px] size-[20px] top-[19px]" data-node-id="137:1182" data-name="Skeleton" />
      </a>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[180px] left-[14px] overflow-clip rounded-[24px] top-[232px] w-[177.5px]" data-node-id="137:1057" data-name="Recovery">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[16px] rounded-[5px] top-[17px] w-[54px]" data-node-id="137:1183" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[124px] rounded-[10px] top-[12px] w-[39px]" data-node-id="137:1184" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[38px] left-[14px] rounded-[6px] top-[48px] w-[55px]" data-node-id="137:1185" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[81px] rounded-[5.5px] top-[76px] w-[24px]" data-node-id="137:1186" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[50px] left-[16px] rounded-[12px] top-[100px] w-[146px]" data-node-id="137:1187" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[16px] rounded-[4px] top-[161px] w-[35px]" data-node-id="137:1188" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[62px] rounded-[4px] top-[161px] w-[48px]" data-node-id="137:1189" data-name="Skeleton" />
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[180px] left-[201.5px] overflow-clip rounded-[24px] top-[232px] w-[177.5px]" data-node-id="137:1084" data-name="Strain">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[16px] rounded-[5px] top-[17px] w-[35px]" data-node-id="137:1190" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[118px] rounded-[4px] top-[20px] w-[38px]" data-node-id="137:1191" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[38px] left-[14px] rounded-[6px] top-[48px] w-[48px]" data-node-id="137:1192" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[72px] rounded-[5.5px] top-[76px] w-[24px]" data-node-id="137:1193" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[52px] left-[16px] rounded-[12px] top-[112px] w-[146px]" data-node-id="137:1194" data-name="Skeleton" />
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[206px] left-[14px] overflow-clip rounded-[24px] top-[422px] w-[365px]" data-node-id="137:1094" data-name="Sleep">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[18px] rounded-[5.5px] top-[18px] w-[35px]" data-node-id="137:1195" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[272px] rounded-[4.5px] top-[19px] w-[65px]" data-node-id="137:1196" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[16px] rounded-[6px] top-[48px] w-[42px]" data-node-id="137:1197" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[70px] rounded-[5.5px] top-[70px] w-[24px]" data-node-id="137:1198" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[95px] rounded-[5px] top-[69px] w-[43px]" data-node-id="137:1199" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[90px] left-[62px] rounded-[12px] top-[94px] w-[284px]" data-node-id="137:1200" data-name="Skeleton" />
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[150px] left-[14px] overflow-clip rounded-[24px] top-[638px] w-[365px]" data-node-id="137:1140" data-name="My Focus">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[18px] rounded-[5.5px] top-[18px] w-[60px]" data-node-id="137:1201" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[18px] rounded-[4px] top-[38px] w-[90px]" data-node-id="137:1202" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[8px] rounded-[12px] top-[58px] w-[349px]" data-node-id="137:1203" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] left-[22px] size-[12px] top-[102px]" data-node-id="137:1176" data-name="Spinner" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1422" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1423" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1424" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1425" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1430" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}