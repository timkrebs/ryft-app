const assetPathPrefix = "https://www.figma.com/api/mcp/asset/0400c5d7-7179-4fea-b926-28a9b094e8cf";
const imgIcon = `${assetPathPrefix}/f80c4bd617d3df0c.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgAvatar = `${assetPathPrefix}/6d6758ea97812253.svg`;
const imgTrend = `${assetPathPrefix}/6d0e3f60b33dd27c.svg`;
const imgGroup = `${assetPathPrefix}/429d61eaa04d2ed8.svg`;
const imgGroup1 = `${assetPathPrefix}/5418c9ac4c2190e5.svg`;
const imgGroup2 = `${assetPathPrefix}/eae297460834495e.svg`;
const imgGroup3 = `${assetPathPrefix}/b5a51fb0181ac2d5.svg`;
const imgGroup4 = `${assetPathPrefix}/66b91933bab56b54.svg`;
const imgGroup5 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;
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

export default function NoDeviceHealth() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="139:1636" data-name="No device · Health">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="139:1637" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="139:1638">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="139:1639" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="139:1640" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="139:1647">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="139:1648" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="139:1649">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="139:1650">
        Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="139:1651">
        Health
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[150px] left-[14px] overflow-clip rounded-[24px] top-[164px] w-[365px]" data-node-id="139:1652" data-name="From your entries">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="139:1653">
          From your entries
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[347px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-right top-[16px] whitespace-nowrap" data-node-id="139:1654">
          Last 7 days
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[50px] whitespace-nowrap" data-node-id="139:1655">
          Readiness estimate
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="139:1656">
          68
        </p>
        <div className="absolute h-[30px] left-[60px] top-[66px] w-[110px]" data-node-id="139:1657" data-name="Trend">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgTrend} />
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[80px] left-[182px] top-[50px] w-px" data-node-id="139:1660" data-name="Divider" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[198px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[50px] whitespace-nowrap" data-node-id="139:1661">
          Sleep
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[198px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="139:1662">
          7h 40m
        </p>
        <div className="absolute h-[28px] left-[272px] top-[70px] w-[76px]" data-node-id="139:1663" data-name="Bars">
          <div className="absolute bg-[var(--sleep,#7862e9)] h-[22px] left-0 rounded-[3px] top-[6px] w-[6px]" data-node-id="139:1664" data-name="Bar" />
          <div className="absolute bg-[var(--sleep,#7862e9)] h-[20px] left-[12px] rounded-[3px] top-[8px] w-[6px]" data-node-id="139:1665" data-name="Bar" />
          <div className="absolute bg-[var(--sleep,#7862e9)] h-[24px] left-[23px] rounded-[3px] top-[4px] w-[6px]" data-node-id="139:1666" data-name="Bar" />
          <div className="absolute bg-[var(--sleep,#7862e9)] h-[17px] left-[35px] rounded-[3px] top-[11px] w-[6px]" data-node-id="139:1667" data-name="Bar" />
          <div className="absolute bg-[var(--sleep,#7862e9)] h-[22px] left-[47px] rounded-[3px] top-[6px] w-[6px]" data-node-id="139:1668" data-name="Bar" />
          <div className="absolute bg-[var(--sleep,#7862e9)] h-[21px] left-[58px] rounded-[3px] top-[7px] w-[6px]" data-node-id="139:1669" data-name="Bar" />
          <div className="absolute bg-[var(--sleep,#7862e9)] h-[24px] left-[70px] rounded-[3px] top-[4px] w-[6px]" data-node-id="139:1670" data-name="Bar" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[112px] whitespace-nowrap" data-node-id="139:1671">
          From check-ins
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[198px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[112px] whitespace-nowrap" data-node-id="139:1672">
          Entered by you
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[332px] whitespace-nowrap" data-node-id="139:1673">
        Needs a device
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[208px] left-[14px] overflow-clip rounded-[24px] top-[356px] w-[365px]" data-node-id="139:1674" data-name="Needs a device">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="139:1675" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="139:1676" data-name="Icon/pulse">
            <div className="absolute inset-[30%_10%]" data-node-id="139:1677" data-name="Group">
              <div className="absolute inset-[-10%_-5%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[17px] whitespace-nowrap" data-node-id="139:1679">
          HRV
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[335px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="139:1680">
          —
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[291px]" data-node-id="139:1681" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="139:1682" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="139:1683" data-name="Icon/heart">
            <div className="absolute inset-[22.9%_17.46%_17.5%_17.46%]" data-node-id="139:1684" data-name="Group">
              <div className="absolute inset-[-6.71%_-6.15%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[69px] whitespace-nowrap" data-node-id="139:1686">
          Resting heart rate
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[335px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[70px] whitespace-nowrap" data-node-id="139:1687">
          —
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[103px] w-[291px]" data-node-id="139:1688" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[114px]" data-node-id="139:1689" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="139:1690" data-name="Icon/drop">
            <div className="absolute bottom-[17.5%] left-1/4 right-1/4 top-[15%]" data-node-id="139:1691" data-name="Group">
              <div className="absolute inset-[-5.93%_-8%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup2} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[121px] whitespace-nowrap" data-node-id="139:1693">
          SpO₂
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[335px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[122px] whitespace-nowrap" data-node-id="139:1694">
          —
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[155px] w-[291px]" data-node-id="139:1695" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[166px]" data-node-id="139:1696" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="139:1697" data-name="Icon/thermo">
            <div className="absolute inset-[15%_34%_10.87%_34%]" data-node-id="139:1698" data-name="Group">
              <div className="absolute inset-[-5.4%_-12.5%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[173px] whitespace-nowrap" data-node-id="139:1700">
          Skin temperature
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[335px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[174px] whitespace-nowrap" data-node-id="139:1701">
          —
        </p>
      </div>
      <div className="[word-break:break-word] absolute bg-[var(--pure,white)] h-[84px] left-[14px] not-italic overflow-clip rounded-[24px] top-[574px] w-[365px]" data-node-id="139:1702" data-name="RYFT Age">
        <p className="absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="139:1703">
          RYFT Age
        </p>
        <p className="absolute font-['Inter:Regular'] font-normal leading-[16px] left-[18px] text-[12px] text-[color:var(--muted,#6c6c73)] top-[38px] w-[329px]" data-node-id="139:1704">
          Needs your resting heart rate. A device measures it, or you can enter it in Apple Health.
        </p>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[60px] left-[14px] overflow-clip rounded-[24px] top-[668px] w-[365px]" data-node-id="139:1705" data-name="Add a device">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[14px]" data-node-id="139:1706" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="139:1707" data-name="Icon/watch">
            <div className="absolute inset-[12.5%_27.5%]" data-node-id="139:1708" data-name="Group">
              <div className="absolute inset-[-5.33%_-8.89%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[11px] whitespace-nowrap" data-node-id="139:1711">
          Add a device
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-left top-[32px] whitespace-nowrap" data-node-id="139:1712">
          Unlocks everything above
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[22px]" data-node-id="139:1713" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="139:1714" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup5} />
            </div>
          </div>
        </div>
      </a>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1511" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1512" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1513" data-name="Hit Fuel" />
      <div className="absolute bg-[#ffffff00] h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1514" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1518" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}