const assetPathPrefix = "https://www.figma.com/api/mcp/asset/1ad32bcf-b6c2-4379-bd06-2d227e03d0d2";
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
  active?: "Fuel";
};

function TabBar({ className, active = "Fuel" }: TabBarProps) {
  return (
    <div className={className || "h-[62px] relative w-[363px]"} data-node-id="131:579">
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[62px] left-0 overflow-clip rounded-[31px] shadow-[0px_10px_28px_0px_#14141f24] top-0 w-[296px]" data-node-id="131:580" data-name="Tab bar">
        <div className="absolute left-[28px] size-[22px] top-[9px]" data-node-id="131:581" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[39.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:583">
          Today
        </p>
        <div className="absolute left-[100px] size-[22px] top-[9px]" data-node-id="131:584" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon1} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[111.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:587">
          Train
        </p>
        <div className="absolute bg-[#e9e9ed] h-[50px] left-[150px] rounded-[25px] top-[5px] w-[66px]" data-node-id="131:588" data-name="Active" />
        <div className="absolute left-[172px] size-[22px] top-[9px]" data-node-id="131:589" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon2} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[183.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:591">
          Fuel
        </p>
        <div className="absolute left-[244px] size-[22px] top-[9px]" data-node-id="131:592" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon3} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[255px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:594">
          Health
        </p>
      </div>
      <div className="absolute left-[307px] size-[56px] top-[3px]" data-node-id="131:595" data-name="Quick add">
        <div className="absolute inset-[-32.14%_-50%_-67.86%_-50%]">
          <img alt="" className="block max-w-none size-full" src={imgQuickAdd} />
        </div>
      </div>
      <div className="absolute left-[324px] size-[22px] top-[20px]" data-node-id="131:596" data-name="Icon">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon4} />
      </div>
    </div>
  );
}

export default function FuelLoading() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="137:1342" data-name="Fuel · Loading">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="137:1343" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="137:1344">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="137:1345" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="137:1346" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="137:1352">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="137:1353" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="137:1354">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="137:1355">
        Updating · last synced 07:12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="137:1356">
        Fuel
      </p>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[204px] left-[14px] overflow-clip rounded-[24px] top-[164px] w-[365px]" data-node-id="137:1358" data-name="Daily balance">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[18px] rounded-[5.5px] top-[18px] w-[82px]" data-node-id="137:1457" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[18px] rounded-[4px] top-[47px] w-[26px]" data-node-id="137:1458" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[22px] left-[17px] rounded-[6px] top-[66px] w-[65px]" data-node-id="137:1459" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[138px] rounded-[4px] top-[47px] w-[32px]" data-node-id="137:1460" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[22px] left-[137px] rounded-[6px] top-[66px] w-[69px]" data-node-id="137:1461" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[40px] left-[124px] rounded-[12px] top-[46px] w-px" data-node-id="137:1462" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[262px] rounded-[4px] top-[47px] w-[46px]" data-node-id="137:1463" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[22px] left-[261px] rounded-[6px] top-[66px] w-[47px]" data-node-id="137:1464" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[40px] left-[248px] rounded-[12px] top-[46px] w-px" data-node-id="137:1465" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[18px] rounded-[4.5px] top-[117px] w-[35px]" data-node-id="137:1466" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[84px] rounded-[4.5px] top-[117px] w-[176px]" data-node-id="137:1467" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[292px] rounded-[4px] top-[118px] w-[48px]" data-node-id="137:1468" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[18px] rounded-[4.5px] top-[144px] w-[29px]" data-node-id="137:1469" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[84px] rounded-[4.5px] top-[144px] w-[176px]" data-node-id="137:1470" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[288px] rounded-[4px] top-[145px] w-[51px]" data-node-id="137:1471" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[18px] rounded-[4.5px] top-[171px] w-[24px]" data-node-id="137:1472" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[84px] rounded-[4.5px] top-[171px] w-[176px]" data-node-id="137:1473" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[300px] rounded-[4px] top-[172px] w-[41px]" data-node-id="137:1474" data-name="Skeleton" />
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[206px] left-[14px] overflow-clip rounded-[24px] top-[378px] w-[365px]" data-node-id="137:1380" data-name="Meals">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[11px] left-[18px] rounded-[5.5px] top-[18px] w-[37px]" data-node-id="137:1475" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[283px] rounded-[10px] top-[12px] w-[64px]" data-node-id="137:1476" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[22px] rounded-[10px] size-[20px] top-[58px]" data-node-id="137:1477" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[58px] rounded-[5px] top-[53px] w-[55px]" data-node-id="137:1478" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[58px] rounded-[4px] top-[73px] w-[118px]" data-node-id="137:1479" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[23px] left-[252px] rounded-[11.5px] top-[57px] w-[66px]" data-node-id="137:1480" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[327px] rounded-[10px] size-[20px] top-[59px]" data-node-id="137:1481" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[22px] rounded-[10px] size-[20px] top-[110px]" data-node-id="137:1482" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[58px] rounded-[5px] top-[105px] w-[36px]" data-node-id="137:1483" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[58px] rounded-[4px] top-[125px] w-[149px]" data-node-id="137:1484" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[23px] left-[251px] rounded-[11.5px] top-[109px] w-[67px]" data-node-id="137:1485" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[327px] rounded-[10px] size-[20px] top-[111px]" data-node-id="137:1486" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[22px] rounded-[10px] size-[20px] top-[162px]" data-node-id="137:1487" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[58px] rounded-[5px] top-[157px] w-[38px]" data-node-id="137:1488" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[8px] left-[58px] rounded-[4px] top-[177px] w-[95px]" data-node-id="137:1489" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[23px] left-[253px] rounded-[11.5px] top-[161px] w-[65px]" data-node-id="137:1490" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[327px] rounded-[10px] size-[20px] top-[163px]" data-node-id="137:1491" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[78px] left-[14px] overflow-clip rounded-[20px] top-[594px] w-[85.25px]" data-node-id="137:1410" data-name="Scan">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[31.6px] rounded-[11px] size-[22px] top-[16px]" data-node-id="137:1492" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[28.1px] rounded-[4.5px] top-[51px] w-[25px]" data-node-id="137:1493" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[78px] left-[107.25px] overflow-clip rounded-[20px] top-[594px] w-[85.25px]" data-node-id="137:1416" data-name="Search">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[31.6px] rounded-[11px] size-[22px] top-[16px]" data-node-id="137:1494" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[22.6px] rounded-[4.5px] top-[51px] w-[34px]" data-node-id="137:1495" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[78px] left-[200.5px] overflow-clip rounded-[20px] top-[594px] w-[85.25px]" data-node-id="137:1421" data-name="Add food">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[31.6px] rounded-[11px] size-[22px] top-[16px]" data-node-id="137:1496" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[16.6px] rounded-[4.5px] top-[51px] w-[45px]" data-node-id="137:1497" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[78px] left-[293.75px] overflow-clip rounded-[20px] top-[594px] w-[85.25px]" data-node-id="137:1426" data-name="AI log">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[31.6px] rounded-[11px] size-[22px] top-[16px]" data-node-id="137:1498" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[26.6px] rounded-[4.5px] top-[51px] w-[28px]" data-node-id="137:1499" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] left-[22px] size-[12px] top-[102px]" data-node-id="137:1454" data-name="Spinner" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1442" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1443" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1444" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1445" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1450" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}