const assetPathPrefix = "https://www.figma.com/api/mcp/asset/824cba6a-5f0f-43c3-9bd0-6290f40963bf";
const imgIcon = `${assetPathPrefix}/f80c4bd617d3df0c.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/ba4f0f73069a6f5a.svg`;
const imgGroup1 = `${assetPathPrefix}/e00607d2ab821aad.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgHitQuickAdd = `${assetPathPrefix}/80282225fa1335d1.svg`;

type TabBarProps = {
  className?: string;
  active?: "Train";
};

function TabBar({ className, active = "Train" }: TabBarProps) {
  return (
    <div className={className || "h-[62px] relative w-[363px]"} data-node-id="131:560">
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[62px] left-0 overflow-clip rounded-[31px] shadow-[0px_10px_28px_0px_#14141f24] top-0 w-[296px]" data-node-id="131:561" data-name="Tab bar">
        <div className="absolute left-[28px] size-[22px] top-[9px]" data-node-id="131:562" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[39.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:564">
          Today
        </p>
        <div className="absolute bg-[#e9e9ed] h-[50px] left-[78px] rounded-[25px] top-[5px] w-[66px]" data-node-id="131:565" data-name="Active" />
        <div className="absolute left-[100px] size-[22px] top-[9px]" data-node-id="131:566" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon1} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[111px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:569">
          Train
        </p>
        <div className="absolute left-[172px] size-[22px] top-[9px]" data-node-id="131:570" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon2} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[183px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:572">
          Fuel
        </p>
        <div className="absolute left-[244px] size-[22px] top-[9px]" data-node-id="131:573" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon3} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[255px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:575">
          Health
        </p>
      </div>
      <div className="absolute left-[307px] size-[56px] top-[3px]" data-node-id="131:576" data-name="Quick add">
        <div className="absolute inset-[-32.14%_-50%_-67.86%_-50%]">
          <img alt="" className="block max-w-none size-full" src={imgQuickAdd} />
        </div>
      </div>
      <div className="absolute left-[324px] size-[22px] top-[20px]" data-node-id="131:577" data-name="Icon">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon4} />
      </div>
    </div>
  );
}

type CircleButtonProps = {
  className?: string;
  icon?: "More" | "Calendar";
};

function CircleButton({ className, icon = "More" }: CircleButtonProps) {
  const isCalendar = icon === "Calendar";
  return (
    <div className={className || "relative size-[40px]"} id={isCalendar ? "node-131_659" : "node-131_642"}>
      <div className="absolute left-0 size-[40px] top-0" id={isCalendar ? "node-131_660" : "node-131_643"} data-name="Glass">
        <div className="absolute inset-[-40%_-60%_-80%_-60%]">
          <img alt="" className="block max-w-none size-full" src={imgGlass} />
        </div>
      </div>
      {icon === "More" && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:644" data-name="Icon/more">
          <div className="absolute inset-[47%_22%]" data-node-id="131:645" data-name="Group">
            <div className="absolute inset-[-66.67%_-7.14%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
      )}
      {isCalendar && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:661" data-name="Icon/calendar">
          <div className="absolute inset-[15%_17.5%_17.5%_17.5%]" data-node-id="131:662" data-name="Group">
            <div className="absolute inset-[-5.93%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

export default function TrainLoadLoading() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="144:1690" data-name="Train · Load · Loading">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="144:1691" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="144:1692">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="144:1693" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="144:1694" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" icon="Calendar" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[196.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="144:1701">
        Train
      </p>
      <CircleButton className="absolute left-[337px] size-[40px] top-[54px]" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[20px] text-[color:var(--carbon,#151515)] top-[112px] tracking-[-0.2px] whitespace-nowrap" data-node-id="144:1703">
        Training load
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[188px] left-[14px] overflow-clip rounded-[24px] top-[146px] w-[178px]" data-node-id="144:1704" data-name="Cardio load">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[16px] rounded-[5px] top-[17px] w-[36px]" data-node-id="144:1846" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[26px] rounded-[5.5px] top-[36px] w-[50px]" data-node-id="144:1847" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[148px] rounded-[8px] size-[16px] top-[14px]" data-node-id="144:1848" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[29px] rounded-[12px] size-[120px] top-[62px]" data-node-id="144:1849" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[22px] left-[73px] rounded-[6px] top-[105px] w-[27px]" data-node-id="144:1850" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[49px] rounded-[4px] top-[163px] w-[69px]" data-node-id="144:1851" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[188px] left-[202px] overflow-clip rounded-[24px] top-[146px] w-[178px]" data-node-id="144:1717" data-name="Muscular load">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[16px] rounded-[5px] top-[17px] w-[50px]" data-node-id="144:1852" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[26px] rounded-[5.5px] top-[36px] w-[50px]" data-node-id="144:1853" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[148px] rounded-[8px] size-[16px] top-[14px]" data-node-id="144:1854" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[29px] rounded-[12px] size-[120px] top-[62px]" data-node-id="144:1855" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[22px] left-[73px] rounded-[6px] top-[105px] w-[28px]" data-node-id="144:1856" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[49px] rounded-[4px] top-[163px] w-[69px]" data-node-id="144:1857" data-name="Skeleton" />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[20px] text-[color:var(--carbon,#151515)] top-[352px] tracking-[-0.2px] whitespace-nowrap" data-node-id="144:1730">
        Cardio
      </p>
      <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[371px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-right top-[357px] whitespace-nowrap" data-node-id="144:1731">
        Edit
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[384px] w-[178px]" data-node-id="144:1732" data-name="Active time">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="144:1858" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[60px]" data-node-id="144:1859" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[14px] rounded-[6px] top-[43px] w-[42px]" data-node-id="144:1860" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[66px] rounded-[4px] top-[49px] w-[24px]" data-node-id="144:1861" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[140px] rounded-[4px] top-[49px] w-[24px]" data-node-id="144:1862" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[384px] w-[178px]" data-node-id="144:1742" data-name="Active energy">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="144:1863" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[75px]" data-node-id="144:1864" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[14px] rounded-[6px] top-[43px] w-[42px]" data-node-id="144:1865" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[66px] rounded-[4px] top-[49px] w-[24px]" data-node-id="144:1866" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[140px] rounded-[4px] top-[49px] w-[24px]" data-node-id="144:1867" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[468px] w-[178px]" data-node-id="144:1751" data-name="VO₂ max">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="144:1868" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[47px]" data-node-id="144:1869" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[14px] rounded-[6px] top-[43px] w-[24px]" data-node-id="144:1870" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[41px] rounded-[4px] top-[49px] w-[44px]" data-node-id="144:1871" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[468px] w-[178px]" data-node-id="144:1758" data-name="HR recovery">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="144:1872" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[65px]" data-node-id="144:1873" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[14px] rounded-[6px] top-[43px] w-[24px]" data-node-id="144:1874" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[40px] rounded-[4px] top-[49px] w-[24px]" data-node-id="144:1875" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[150px] rounded-[4px] top-[49px] w-[24px]" data-node-id="144:1876" data-name="Skeleton" />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[20px] text-[color:var(--carbon,#151515)] top-[562px] tracking-[-0.2px] whitespace-nowrap" data-node-id="144:1767">
        Strength
      </p>
      <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[371px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-right top-[567px] whitespace-nowrap" data-node-id="144:1768">
        Edit
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[594px] w-[178px]" data-node-id="144:1769" data-name="Total sets">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="144:1877" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[53px]" data-node-id="144:1878" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[14px] rounded-[6px] top-[43px] w-[24px]" data-node-id="144:1879" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[129px] rounded-[4px] top-[49px] w-[30px]" data-node-id="144:1880" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[594px] w-[178px]" data-node-id="144:1776" data-name="Volume">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="144:1881" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[41px]" data-node-id="144:1882" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[14px] rounded-[6px] top-[43px] w-[44px]" data-node-id="144:1883" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[69px] rounded-[4px] top-[49px] w-[24px]" data-node-id="144:1884" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[140px] rounded-[4px] top-[49px] w-[24px]" data-node-id="144:1885" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[130px] left-[14px] overflow-clip rounded-[24px] top-[680px] w-[365px]" data-node-id="144:1785" data-name="Muscle freshness">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[18px] rounded-[5.5px] top-[18px] w-[110px]" data-node-id="144:1886" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[331px] rounded-[8px] size-[16px] top-[14px]" data-node-id="144:1887" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[18px] rounded-[5px] top-[49px] w-[31px]" data-node-id="144:1888" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[142px] rounded-[4px] top-[50px] w-[26px]" data-node-id="144:1889" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[18px] rounded-[10px] top-[60px] w-[155px]" data-node-id="144:1890" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[192px] rounded-[5px] top-[49px] w-[24px]" data-node-id="144:1891" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[321px] rounded-[4px] top-[50px] w-[24px]" data-node-id="144:1892" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[192px] rounded-[10px] top-[60px] w-[155px]" data-node-id="144:1893" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[18px] rounded-[5px] top-[89px] w-[35px]" data-node-id="144:1894" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[147px] rounded-[4px] top-[90px] w-[24px]" data-node-id="144:1895" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[18px] rounded-[10px] top-[100px] w-[155px]" data-node-id="144:1896" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[192px] rounded-[5px] top-[89px] w-[35px]" data-node-id="144:1897" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[321px] rounded-[4px] top-[90px] w-[24px]" data-node-id="144:1898" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[192px] rounded-[10px] top-[100px] w-[155px]" data-node-id="144:1899" data-name="Skeleton" />
      </div>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="144:3545" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="144:3547" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="144:3549" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="144:3551" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="144:3553" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}