const assetPathPrefix = "https://www.figma.com/api/mcp/asset/857a7413-1f6f-457d-ab05-43b185bcbd08";
const imgIcon = `${assetPathPrefix}/458e8711a51e9b49.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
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

type CircleButtonProps = {
  className?: string;
  icon?: "Back";
};

function CircleButton({ className, icon = "Back" }: CircleButtonProps) {
  return (
    <div className={className || "relative size-[40px]"} data-node-id="131:632">
      <div className="absolute left-0 size-[40px] top-0" data-node-id="131:633" data-name="Glass">
        <div className="absolute inset-[-40%_-60%_-80%_-60%]">
          <img alt="" className="block max-w-none size-full" src={imgGlass} />
        </div>
      </div>
      <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:634" data-name="Icon/left">
        <div className="absolute inset-[20%_40%_20%_30%]" data-node-id="131:635" data-name="Group">
          <div className="absolute inset-[-6.67%_-13.33%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup} />
          </div>
        </div>
      </div>
    </div>
  );
}

export default function RecoveryDetailLoading() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="144:1322" data-name="Recovery detail · Loading">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="144:1323" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="144:1324">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="144:1325" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="144:1326" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="144:1333">
        Updating · last synced 07:12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="144:1334">
        Recovery
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[58px] left-[14px] overflow-clip rounded-[20px] top-[164px] w-[365px]" data-node-id="144:1335" data-name="Briefing">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[10px] rounded-[12px] size-[38px] top-[10px]" data-node-id="144:1445" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[60px] rounded-[5px] top-[14px] w-[95px]" data-node-id="144:1446" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[60px] rounded-[4px] top-[34px] w-[134px]" data-node-id="144:1447" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[150px] left-[14px] overflow-clip rounded-[24px] top-[232px] w-[365px]" data-node-id="144:1343" data-name="Recovery score">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[16px] rounded-[5px] top-[17px] w-[54px]" data-node-id="144:1448" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[310px] rounded-[10px] top-[12px] w-[39px]" data-node-id="144:1449" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[38px] left-[14px] rounded-[6px] top-[47px] w-[55px]" data-node-id="144:1450" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[82px] rounded-[5.5px] top-[70px] w-[24px]" data-node-id="144:1451" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[16px] rounded-[4px] top-[123px] w-[92px]" data-node-id="144:1452" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[64px] left-[188px] rounded-[12px] top-[66px] w-[161px]" data-node-id="144:1453" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[226px] left-[14px] overflow-clip rounded-[24px] top-[392px] w-[365px]" data-node-id="144:1367" data-name="What moved it">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[18px] rounded-[5.5px] top-[18px] w-[89px]" data-node-id="144:1454" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[208px] rounded-[4.5px] top-[19px] w-[118px]" data-node-id="144:1455" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[18px] rounded-[5px] top-[55px] w-[24px]" data-node-id="144:1456" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[136px] rounded-[10px] top-[50px] w-[130px]" data-node-id="144:1457" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[308px] rounded-[5px] top-[55px] w-[33px]" data-node-id="144:1458" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[18px] rounded-[5px] top-[97px] w-[59px]" data-node-id="144:1459" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[136px] rounded-[10px] top-[92px] w-[130px]" data-node-id="144:1460" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[299px] rounded-[5px] top-[97px] w-[41px]" data-node-id="144:1461" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[18px] rounded-[5px] top-[139px] w-[30px]" data-node-id="144:1462" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[136px] rounded-[10px] top-[134px] w-[130px]" data-node-id="144:1463" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[318px] rounded-[5px] top-[139px] w-[25px]" data-node-id="144:1464" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[18px] rounded-[5px] top-[181px] w-[87px]" data-node-id="144:1465" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[136px] rounded-[10px] top-[176px] w-[130px]" data-node-id="144:1466" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[320px] rounded-[5px] top-[181px] w-[24px]" data-node-id="144:1467" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[628px] w-[178px]" data-node-id="144:1397" data-name="Resp. rate">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="144:1468" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[54px]" data-node-id="144:1469" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[14px] rounded-[6px] top-[43px] w-[31px]" data-node-id="144:1470" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[54px] rounded-[4px] top-[49px] w-[24px]" data-node-id="144:1471" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[130px] rounded-[4px] top-[49px] w-[29px]" data-node-id="144:1472" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[628px] w-[178px]" data-node-id="144:1405" data-name="Skin temp">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="144:1473" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[54px]" data-node-id="144:1474" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[14px] rounded-[6px] top-[43px] w-[35px]" data-node-id="144:1475" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[58px] rounded-[4px] top-[49px] w-[24px]" data-node-id="144:1476" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[121px] rounded-[4px] top-[49px] w-[37px]" data-node-id="144:1477" data-name="Skeleton" />
      </div>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] left-[22px] rounded-[24px] size-[12px] top-[102px]" data-node-id="144:1478" data-name="Skeleton" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="144:3525" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="144:3527" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="144:3529" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="144:3531" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="144:3533" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}