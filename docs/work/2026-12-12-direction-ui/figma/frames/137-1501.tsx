const assetPathPrefix = "https://www.figma.com/api/mcp/asset/3fd22d60-4e7b-4ee1-a8b0-56dad82e4d7c";
const imgIcon = `${assetPathPrefix}/f80c4bd617d3df0c.svg`;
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

export default function HealthLoading() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="137:1501" data-name="Health · Loading">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="137:1502" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="137:1503">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="137:1504" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="137:1505" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="137:1511">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="137:1512" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="137:1513">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="137:1514">
        Updating · last synced 07:12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="137:1515">
        Health
      </p>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <div className="absolute bg-[var(--pure,white)] h-[116px] left-[14px] overflow-clip rounded-[24px] top-[164px] w-[365px]" data-node-id="137:1517" data-name="My Focus">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[18px] rounded-[5.5px] top-[16px] w-[60px]" data-node-id="137:1656" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[18px] rounded-[4px] top-[37px] w-[148px]" data-node-id="137:1657" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[327px] rounded-[10px] size-[20px] top-[18px]" data-node-id="137:1658" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[12px] rounded-[12px] top-[58px] w-[63px]" data-node-id="137:1659" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[81px] rounded-[12px] top-[58px] w-[63px]" data-node-id="137:1660" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[150px] rounded-[12px] top-[58px] w-[63px]" data-node-id="137:1661" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[219px] rounded-[12px] top-[58px] w-[63px]" data-node-id="137:1662" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[48px] left-[288px] rounded-[12px] top-[58px] w-[63px]" data-node-id="137:1663" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[140px] left-[14px] overflow-clip rounded-[24px] top-[290px] w-[365px]" data-node-id="137:1543" data-name="Heart">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[16px] rounded-[8px] size-[16px] top-[12px]" data-node-id="137:1664" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[40px] rounded-[5px] top-[14px] w-[24px]" data-node-id="137:1665" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[39px] rounded-[6px] top-[36px] w-[24px]" data-node-id="137:1666" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[66px] rounded-[4px] top-[42px] w-[24px]" data-node-id="137:1667" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[99px] rounded-[4px] top-[42px] w-[49px]" data-node-id="137:1668" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[30px] left-[225px] rounded-[12px] top-[30px] w-[124px]" data-node-id="137:1669" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[16px] rounded-[8px] size-[16px] top-[84px]" data-node-id="137:1670" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[40px] rounded-[5px] top-[86px] w-[100px]" data-node-id="137:1671" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[40px] rounded-[6px] top-[108px] w-[24px]" data-node-id="137:1672" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[66px] rounded-[4px] top-[114px] w-[24px]" data-node-id="137:1673" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[106px] rounded-[4px] top-[114px] w-[64px]" data-node-id="137:1674" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[30px] left-[225px] rounded-[12px] top-[100px] w-[124px]" data-node-id="137:1675" data-name="Skeleton" />
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[88px] left-[14px] overflow-clip rounded-[20px] top-[440px] w-[177.5px]" data-node-id="137:1565" data-name="Sleep">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="137:1676" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[31px]" data-node-id="137:1677" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[14px] rounded-[6px] top-[42px] w-[56px]" data-node-id="137:1678" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[24px] rounded-[4px] top-[67px] w-[24px]" data-node-id="137:1679" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[30px] left-[96px] rounded-[12px] top-[44px] w-[70px]" data-node-id="137:1680" data-name="Skeleton" />
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[88px] left-[201.5px] overflow-clip rounded-[20px] top-[440px] w-[177.5px]" data-node-id="137:1584" data-name="SpO₂">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="137:1681" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[28px]" data-node-id="137:1682" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[14px] rounded-[6px] top-[42px] w-[33px]" data-node-id="137:1683" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[30px] left-[96px] rounded-[12px] top-[44px] w-[70px]" data-node-id="137:1684" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[88px] left-[14px] overflow-clip rounded-[20px] top-[538px] w-[177.5px]" data-node-id="137:1601" data-name="Temp">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="137:1685" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[31px]" data-node-id="137:1686" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[14px] rounded-[6px] top-[42px] w-[56px]" data-node-id="137:1687" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[24px] rounded-[4px] top-[67px] w-[63px]" data-node-id="137:1688" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[26px] left-[100px] rounded-[12px] top-[36px] w-[66px]" data-node-id="137:1689" data-name="Skeleton" />
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[88px] left-[201.5px] overflow-clip rounded-[20px] top-[538px] w-[177.5px]" data-node-id="137:1612" data-name="Trends">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="137:1690" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[37px]" data-node-id="137:1691" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[38px] rounded-[4.5px] top-[43px] w-[76px]" data-node-id="137:1692" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[146px] rounded-[10px] size-[20px] top-[34px]" data-node-id="137:1693" data-name="Skeleton" />
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[132px] left-[14px] overflow-clip rounded-[24px] top-[636px] w-[365px]" data-node-id="137:1619" data-name="Measurement timeline">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[18px] rounded-[5.5px] top-[18px] w-[138px]" data-node-id="137:1694" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[18px] rounded-[4.5px] top-[45px] w-[30px]" data-node-id="137:1695" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[16px] rounded-[12px] size-[24px] top-[66px]" data-node-id="137:1696" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[50px] rounded-[5px] top-[73px] w-[30px]" data-node-id="137:1697" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[272px] rounded-[5px] top-[73px] w-[40px]" data-node-id="137:1698" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[327px] rounded-[10px] size-[20px] top-[68px]" data-node-id="137:1699" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] left-[22px] size-[12px] top-[102px]" data-node-id="137:1653" data-name="Spinner" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1452" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1453" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1454" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1455" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1460" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}