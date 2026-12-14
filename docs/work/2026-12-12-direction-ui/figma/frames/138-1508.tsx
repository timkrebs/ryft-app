const assetPathPrefix = "https://www.figma.com/api/mcp/asset/882381fa-1b6e-4869-84e8-18c55d0a4344";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgStateDot = `${assetPathPrefix}/0abeb83576f6013b.svg`;
const imgGroup1 = `${assetPathPrefix}/4daa5043e72690cf.svg`;
const imgGroup2 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;
const imgGroup3 = `${assetPathPrefix}/66b91933bab56b54.svg`;
const imgGroup4 = `${assetPathPrefix}/a5f7e834e1252525.svg`;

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

export default function ProfileDevicesAndSync() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="138:1508" data-name="Profile · Devices and sync">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="138:1509" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="138:1510">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="138:1511" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="138:1512" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="138:1524">
        Devices and sync
      </p>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="138:1525" data-name="Home indicator" />
      <div className="absolute bg-[var(--pure,white)] h-[84px] left-[14px] overflow-clip rounded-[24px] top-[104px] w-[365px]" data-node-id="138:1526" data-name="Status">
        <div className="absolute left-[18px] size-[8px] top-[25px]" data-node-id="138:1527" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[34px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[16px] whitespace-nowrap" data-node-id="138:1528">
          All synced
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[48px] whitespace-nowrap" data-node-id="138:1529">
          Last sync 07:12 · 2 sources
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[256px] overflow-clip rounded-[18px] top-[24px] w-[93px]" data-node-id="138:1530" data-name="Sync now">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[47px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[10px] whitespace-nowrap" data-node-id="138:1531">
            Sync now
          </p>
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[208px] whitespace-nowrap" data-node-id="138:1532">
        Sources
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[172px] left-[14px] overflow-clip rounded-[24px] top-[232px] w-[365px]" data-node-id="138:1533" data-name="Sources">
        <div className="absolute bg-[#24a56724] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[14px]" data-node-id="138:1534" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="138:1535" data-name="Icon/watch">
            <div className="absolute inset-[12.5%_27.5%]" data-node-id="138:1536" data-name="Group">
              <div className="absolute inset-[-5.33%_-8.89%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="138:1539">
          Garmin
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="138:1540">
          Direct · sleep, HRV, workouts
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[22px]" data-node-id="138:1541" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1542" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[59px] w-[291px]" data-node-id="138:1544" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[74px]" data-node-id="138:1545" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="138:1546" data-name="Icon/watch">
            <div className="absolute inset-[12.5%_27.5%]" data-node-id="138:1547" data-name="Group">
              <div className="absolute inset-[-5.33%_-8.89%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[71px] whitespace-nowrap" data-node-id="138:1550">
          Apple Watch
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[92px] whitespace-nowrap" data-node-id="138:1551">
          Via Apple Health
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[82px]" data-node-id="138:1552" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1553" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[119px] w-[291px]" data-node-id="138:1555" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[130px]" data-node-id="138:1556" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="138:1557" data-name="Icon/plus">
            <div className="absolute inset-[20%]" data-node-id="138:1558" data-name="Group">
              <div className="absolute inset-[-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[137px] whitespace-nowrap" data-node-id="138:1560">
          Add a device
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[138px]" data-node-id="138:1561" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1562" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[424px] whitespace-nowrap" data-node-id="138:1564">
        More
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[104px] left-[14px] overflow-clip rounded-[24px] top-[448px] w-[365px]" data-node-id="138:1565" data-name="More">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="138:1566">
          Apple Health
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="138:1567" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1568" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[329px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-right top-[18px] whitespace-nowrap" data-node-id="138:1570">
          Connected
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[51px] w-[333px]" data-node-id="138:1571" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="138:1572">
          Advanced
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="138:1573" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1574" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <a className="absolute bg-[#ffffff00] block cursor-pointer h-[52px] left-0 top-0 w-[365px]" data-node-id="144:3659" data-name="Hit Apple Health" />
        <a className="absolute bg-[#ffffff00] block cursor-pointer h-[52px] left-0 top-[52px] w-[365px]" data-node-id="144:3661" data-name="Hit Advanced" />
      </div>
    </div>
  );
}