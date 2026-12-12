const assetPathPrefix = "https://www.figma.com/api/mcp/asset/4b255a68-7376-4a9e-ae62-6aa1d61c3a49";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgTrack = `${assetPathPrefix}/01a0710490739fbc.svg`;
const imgAsleep = `${assetPathPrefix}/1dc9bfdc07a04932.svg`;
const imgTicks = `${assetPathPrefix}/ac86d192aa2f1b85.svg`;
const imgHandleBedtime = `${assetPathPrefix}/46f43189081534e3.svg`;
const imgGroup1 = `${assetPathPrefix}/820629bc4809f3dd.svg`;
const imgGroup2 = `${assetPathPrefix}/f337cda210c3a927.svg`;

type CircleButtonProps = {
  className?: string;
  icon?: "Close";
};

function CircleButton({ className, icon = "Close" }: CircleButtonProps) {
  return (
    <div className={className || "relative size-[40px]"} data-node-id="131:637">
      <div className="absolute left-0 size-[40px] top-0" data-node-id="131:638" data-name="Glass">
        <div className="absolute inset-[-40%_-60%_-80%_-60%]">
          <img alt="" className="block max-w-none size-full" src={imgGlass} />
        </div>
      </div>
      <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:639" data-name="Icon/x">
        <div className="absolute inset-1/4" data-node-id="131:640" data-name="Group">
          <div className="absolute inset-[-8%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup} />
          </div>
        </div>
      </div>
    </div>
  );
}

export default function NoDeviceAddSleep() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="139:1376" data-name="No device · Add sleep">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="139:1377" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="139:1378">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="139:1379" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="139:1380" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="139:1392">
        Add sleep
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[308px] left-[14px] overflow-clip rounded-[24px] top-[104px] w-[365px]" data-node-id="139:1393" data-name="Dial">
        <div className="absolute left-[52.5px] size-[260px] top-[24px]" data-node-id="139:1394" data-name="Sleep dial">
          <div className="absolute left-0 size-[260px] top-0" data-node-id="139:1395" data-name="Track">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgTrack} />
          </div>
          <div className="absolute left-0 size-[260px] top-0" data-node-id="139:1397" data-name="Asleep">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAsleep} />
          </div>
          <div className="absolute left-0 size-[260px] top-0" data-node-id="139:1399" data-name="Ticks">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgTicks} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[123px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[50px] whitespace-nowrap" data-node-id="139:1424">
            00
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[197px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[124px] whitespace-nowrap" data-node-id="139:1425">
            06
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[124px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[198px] whitespace-nowrap" data-node-id="139:1426">
            12
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[50px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[124px] whitespace-nowrap" data-node-id="139:1427">
            18
          </p>
          <div className="absolute left-[90.11px] size-[30px] top-[2.73px]" data-node-id="139:1428" data-name="Handle Bedtime">
            <div className="absolute inset-[-13.33%_-20%_-26.67%_-20%]">
              <img alt="" className="block max-w-none size-full" src={imgHandleBedtime} />
            </div>
          </div>
          <div className="absolute left-[97.11px] overflow-clip size-[16px] top-[9.73px]" data-node-id="139:1429" data-name="Icon/moon">
            <div className="absolute inset-[20%_20%_15.46%_15.46%]" data-node-id="139:1430" data-name="Group">
              <div className="absolute inset-[-6.2%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
          <div className="absolute left-[227.27px] size-[30px] top-[139.89px]" data-node-id="139:1432" data-name="Handle Wake">
            <div className="absolute inset-[-13.33%_-20%_-26.67%_-20%]">
              <img alt="" className="block max-w-none size-full" src={imgHandleBedtime} />
            </div>
          </div>
          <div className="absolute left-[234.27px] overflow-clip size-[16px] top-[146.89px]" data-node-id="139:1433" data-name="Icon/sun">
            <div className="absolute inset-[12.5%]" data-node-id="139:1434" data-name="Group">
              <div className="absolute inset-[-5.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup2} />
              </div>
            </div>
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[77px] not-italic text-[30px] text-[color:var(--carbon,#151515)] top-[104px] tracking-[-0.9px] whitespace-nowrap" data-node-id="139:1437">
            7h 40m
          </p>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[130px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-center top-[142px] whitespace-nowrap" data-node-id="139:1438">
            asleep
          </p>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[422px] w-[178px]" data-node-id="139:1439" data-name="Bedtime">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="139:1440" data-name="Icon/moon">
          <div className="absolute inset-[20%_20%_15.46%_15.46%]" data-node-id="139:1441" data-name="Group">
            <div className="absolute inset-[-6.2%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="139:1443">
          Bedtime
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="139:1444">
          23:10
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[164px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[46px] whitespace-nowrap" data-node-id="139:1445">
          Fri
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[422px] w-[178px]" data-node-id="139:1446" data-name="Wake">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="139:1447" data-name="Icon/sun">
          <div className="absolute inset-[12.5%]" data-node-id="139:1448" data-name="Group">
            <div className="absolute inset-[-5.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="139:1451">
          Wake
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="139:1452">
          06:50
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[164px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[46px] whitespace-nowrap" data-node-id="139:1453">
          Sat
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[520px] whitespace-nowrap" data-node-id="139:1454">
        How was it?
      </p>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[40px] left-[16px] overflow-clip rounded-[20px] top-[552px] w-[60px]" data-node-id="139:1455" data-name="Chip Poor">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[29px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[11px] whitespace-nowrap" data-node-id="139:1456">
          Poor
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[40px] left-[84px] overflow-clip rounded-[20px] top-[552px] w-[49px]" data-node-id="139:1457" data-name="Chip OK">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[13px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="139:1458">
          OK
        </p>
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[40px] left-[141px] overflow-clip rounded-[20px] top-[552px] w-[65px]" data-node-id="139:1459" data-name="Chip Good">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[32.5px] not-italic text-[14px] text-[color:var(--pure,white)] text-center top-[12px] whitespace-nowrap" data-node-id="139:1460">
          Good
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[40px] left-[214px] overflow-clip rounded-[20px] top-[552px] w-[65px]" data-node-id="139:1461" data-name="Chip Great">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[31.5px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[11px] whitespace-nowrap" data-node-id="139:1462">
          Great
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[610px] whitespace-nowrap" data-node-id="139:1463">
        Drag the handles or tap a time to type it.
      </p>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[762px] w-[361px]" data-node-id="139:1464" data-name="CTA">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I139:1464;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I139:1464;131:621">
            Save sleep
          </p>
        </div>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="139:1467" data-name="Home indicator" />
    </div>
  );
}