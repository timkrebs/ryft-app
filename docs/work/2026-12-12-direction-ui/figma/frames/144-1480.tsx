const assetPathPrefix = "https://www.figma.com/api/mcp/asset/26c37400-91c1-46be-a797-0f6672c071a5";
const imgIcon = `${assetPathPrefix}/458e8711a51e9b49.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgBack = `${assetPathPrefix}/669512a34c693ffc.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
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

export default function SleepDetailLoading() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="144:1480" data-name="Sleep detail · Loading">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="144:1481" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="144:1482">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="144:1483" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="144:1484" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="144:1490">
        Updating · last synced 07:12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="144:1491">
        Sleep
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[58px] left-[14px] overflow-clip rounded-[20px] top-[164px] w-[365px]" data-node-id="144:1492" data-name="Tonight">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[10px] rounded-[12px] size-[38px] top-[10px]" data-node-id="144:1642" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[60px] rounded-[5px] top-[14px] w-[77px]" data-node-id="144:1643" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[60px] rounded-[4px] top-[34px] w-[160px]" data-node-id="144:1644" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[335px] rounded-[10px] size-[20px] top-[19px]" data-node-id="144:1645" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[206px] left-[14px] overflow-clip rounded-[24px] top-[232px] w-[365px]" data-node-id="144:1501" data-name="Sleep score">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[18px] rounded-[5.5px] top-[18px] w-[73px]" data-node-id="144:1646" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[272px] rounded-[4.5px] top-[19px] w-[65px]" data-node-id="144:1647" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[16px] rounded-[6px] top-[48px] w-[42px]" data-node-id="144:1648" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[70px] rounded-[5.5px] top-[70px] w-[24px]" data-node-id="144:1649" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[95px] rounded-[5px] top-[69px] w-[43px]" data-node-id="144:1650" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[90px] left-[62px] rounded-[12px] top-[94px] w-[284px]" data-node-id="144:1651" data-name="Skeleton" />
      </div>
      <a className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" data-node-id="144:1547" data-name="Back">
        <div className="absolute inset-[-30%_-45%_-60%_-45%]">
          <img alt="" className="block max-w-none size-full" src={imgBack} />
        </div>
      </a>
      <div className="absolute left-[25px] overflow-clip size-[20px] top-[64px]" data-node-id="144:1548" data-name="Icon left">
        <div className="absolute inset-[20%_40%_20%_30%]" data-node-id="144:1549" data-name="Group">
          <div className="absolute inset-[-6.67%_-13.33%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup} />
          </div>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[150px] left-[14px] overflow-clip rounded-[24px] top-[448px] w-[365px]" data-node-id="144:1551" data-name="Stages">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[18px] rounded-[5.5px] top-[18px] w-[43px]" data-node-id="144:1652" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[275px] rounded-[4.5px] top-[19px] w-[61px]" data-node-id="144:1653" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[34px] rounded-[4.5px] top-[49px] w-[32px]" data-node-id="144:1654" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-[92px] rounded-[3px] top-[51px] w-[150px]" data-node-id="144:1655" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[281px] rounded-[4.5px] top-[49px] w-[24px]" data-node-id="144:1656" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[329px] rounded-[4.5px] top-[49px] w-[24px]" data-node-id="144:1657" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[34px] rounded-[4.5px] top-[74px] w-[24px]" data-node-id="144:1658" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-[92px] rounded-[3px] top-[76px] w-[150px]" data-node-id="144:1659" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[263px] rounded-[4.5px] top-[74px] w-[37px]" data-node-id="144:1660" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[322px] rounded-[4.5px] top-[74px] w-[24px]" data-node-id="144:1661" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-[92px] rounded-[3px] top-[101px] w-[150px]" data-node-id="144:1662" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[261px] rounded-[4.5px] top-[99px] w-[38px]" data-node-id="144:1663" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[322px] rounded-[4.5px] top-[99px] w-[24px]" data-node-id="144:1664" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[34px] rounded-[4.5px] top-[124px] w-[26px]" data-node-id="144:1665" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-[92px] rounded-[3px] top-[126px] w-[150px]" data-node-id="144:1666" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[263px] rounded-[4.5px] top-[124px] w-[37px]" data-node-id="144:1667" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[322px] rounded-[4.5px] top-[124px] w-[24px]" data-node-id="144:1668" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[608px] w-[178px]" data-node-id="144:1578" data-name="Efficiency">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="144:1669" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[54px]" data-node-id="144:1670" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[14px] rounded-[6px] top-[43px] w-[24px]" data-node-id="144:1671" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[39px] rounded-[4px] top-[49px] w-[24px]" data-node-id="144:1672" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[107px] rounded-[4px] top-[49px] w-[48px]" data-node-id="144:1673" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[608px] w-[178px]" data-node-id="144:1588" data-name="HRV">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="144:1674" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[24px]" data-node-id="144:1675" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[14px] rounded-[6px] top-[43px] w-[24px]" data-node-id="144:1676" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[41px] rounded-[4px] top-[49px] w-[24px]" data-node-id="144:1677" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[106px] rounded-[4px] top-[49px] w-[49px]" data-node-id="144:1678" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[692px] w-[178px]" data-node-id="144:1597" data-name="Resp. rate">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="144:1679" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[54px]" data-node-id="144:1680" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[14px] rounded-[6px] top-[43px] w-[31px]" data-node-id="144:1681" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[54px] rounded-[4px] top-[49px] w-[24px]" data-node-id="144:1682" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[130px] rounded-[4px] top-[49px] w-[29px]" data-node-id="144:1683" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[692px] w-[178px]" data-node-id="144:1605" data-name="Sleep debt">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] rounded-[8px] size-[16px] top-[12px]" data-node-id="144:1684" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[38px] rounded-[5px] top-[14px] w-[58px]" data-node-id="144:1685" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[13px] left-[14px] rounded-[6px] top-[43px] w-[57px]" data-node-id="144:1686" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[100px] rounded-[4px] top-[49px] w-[54px]" data-node-id="144:1687" data-name="Skeleton" />
      </div>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] left-[22px] rounded-[24px] size-[12px] top-[102px]" data-node-id="144:1688" data-name="Skeleton" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="144:3535" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="144:3537" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="144:3539" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="144:3541" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="144:3543" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}