const assetPathPrefix = "https://www.figma.com/api/mcp/asset/b6cedadf-1ed0-488a-a922-74d2612da42c";
const imgIcon = `${assetPathPrefix}/458e8711a51e9b49.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgAvatar = `${assetPathPrefix}/6d6758ea97812253.svg`;
const imgGroup = `${assetPathPrefix}/8cc0c1051a35f730.svg`;
const imgGroup1 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;
const imgGroup2 = `${assetPathPrefix}/66b91933bab56b54.svg`;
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

export default function NoDeviceTodayCheckedIn() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="139:1468" data-name="No device · Today (checked in)">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="139:1469" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="139:1470">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="139:1471" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="139:1472" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="139:1479">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="139:1480" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="139:1481">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="139:1482">
        Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="139:1483">
        Today
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[58px] left-[14px] overflow-clip rounded-[20px] top-[164px] w-[365px]" data-node-id="139:1484" data-name="Banner">
        <div className="absolute bg-[#24a56729] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="139:1485" data-name="Icon tile">
          <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="139:1486" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="139:1487" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="139:1489">
          Check-in saved
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[31px] whitespace-nowrap" data-node-id="139:1490">
          Your estimate uses it until tomorrow morning.
        </p>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[172px] left-[14px] overflow-clip rounded-[24px] top-[232px] w-[365px]" data-node-id="139:1491" data-name="Readiness">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="139:1492">
          Readiness
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[289px] overflow-clip rounded-[10px] top-[13px] w-[58px]" data-node-id="139:1494" data-name="Tag Estimate">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[29px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-center top-[4px] whitespace-nowrap" data-node-id="139:1493">
            Estimate
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[52px] text-[color:var(--carbon,#151515)] text-left top-[34px] tracking-[-1.56px] whitespace-nowrap" data-node-id="139:1495">
          68
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[92px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-left top-[68px] whitespace-nowrap" data-node-id="139:1496">
          Range 61 – 75
        </p>
        <div className="absolute h-[20px] left-[18px] top-[104px] w-[329px]" data-node-id="139:1497" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[329px]" data-node-id="139:1498" data-name="Track" />
          <div className="absolute bg-[#24a56752] h-[6px] left-[201px] rounded-[3px] top-[7px] w-[46px]" data-node-id="139:1499" data-name="Band" />
          <div className="absolute bg-[var(--carbon,#151515)] h-[18px] left-[222px] rounded-[2px] top-px w-[4px]" data-node-id="139:1500" data-name="Needle" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-left top-[138px] whitespace-nowrap" data-node-id="139:1501">
          From your check-in, last night and recent training.
        </p>
      </a>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[112px] left-[14px] overflow-clip rounded-[24px] top-[414px] w-[365px]" data-node-id="139:1502" data-name="Sleep">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="139:1503">
          Sleep
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[259px] overflow-clip rounded-[10px] top-[13px] w-[88px]" data-node-id="139:1505" data-name="Tag Entered by you">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[44px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-center top-[4px] whitespace-nowrap" data-node-id="139:1504">
            Entered by you
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[30px] text-[color:var(--carbon,#151515)] text-left top-[38px] tracking-[-0.9px] whitespace-nowrap" data-node-id="139:1506">
          7h 40m
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[133px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-left top-[54px] whitespace-nowrap" data-node-id="139:1507">
          23:10 – 06:50 · Good
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-left top-[84px] whitespace-nowrap" data-node-id="139:1508">
          Stages and a sleep score need a device.
        </p>
        <div className="absolute left-[331px] overflow-clip size-[16px] top-[46px]" data-node-id="139:1509" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="139:1510" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[536px] w-[365px]" data-node-id="139:1512" data-name="Strain">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="139:1513">
          Strain
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[224px] overflow-clip rounded-[10px] top-[13px] w-[123px]" data-node-id="139:1515" data-name="Tag From logged workouts">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[61.5px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-center top-[4px] whitespace-nowrap" data-node-id="139:1514">
            From logged workouts
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[44px] whitespace-nowrap" data-node-id="139:1516">
          Yesterday · Strength · 55 min · effort 7
        </p>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[60px] left-[14px] overflow-clip rounded-[24px] top-[622px] w-[365px]" data-node-id="139:1517" data-name="Add a device">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[14px]" data-node-id="139:1518" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="139:1519" data-name="Icon/watch">
            <div className="absolute inset-[12.5%_27.5%]" data-node-id="139:1520" data-name="Group">
              <div className="absolute inset-[-5.33%_-8.89%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup2} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[11px] whitespace-nowrap" data-node-id="139:1523">
          Add a device
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-left top-[32px] whitespace-nowrap" data-node-id="139:1524">
          For measured recovery and sleep stages
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[22px]" data-node-id="139:1525" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="139:1526" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </a>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <div className="absolute bg-[#ffffff00] h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1492" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1493" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1494" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1495" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1499" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}