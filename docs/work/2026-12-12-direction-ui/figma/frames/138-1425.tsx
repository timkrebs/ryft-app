const assetPathPrefix = "https://www.figma.com/api/mcp/asset/10f6606c-9de9-46da-a673-fe8de114e648";
const imgStateOn = `${assetPathPrefix}/3e1218127ebf8f0b.svg`;
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgTrack = `${assetPathPrefix}/f8e769fa0ec05365.svg`;
const imgAsleep = `${assetPathPrefix}/2bd8616566640a4b.svg`;
const imgTicks = `${assetPathPrefix}/14a6ecf610401e6b.svg`;
const imgHandleBedtime = `${assetPathPrefix}/46f43189081534e3.svg`;
const imgGroup1 = `${assetPathPrefix}/820629bc4809f3dd.svg`;
const imgGroup2 = `${assetPathPrefix}/f337cda210c3a927.svg`;
const imgGroup3 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;

type ToggleProps = {
  className?: string;
  state?: "On";
};

function Toggle({ className, state = "On" }: ToggleProps) {
  return (
    <div className={className || "h-[31px] relative w-[51px]"} data-node-id="131:724">
      <div className="absolute inset-[0_-1.96%_-6.45%_0]">
        <img alt="" className="block max-w-none size-full" src={imgStateOn} />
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

export default function ProfileBedtimeAndWake() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="138:1425" data-name="Profile · Bedtime and wake">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="138:1426" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="138:1427">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="138:1428" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="138:1429" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="138:1441">
        Bedtime and wake
      </p>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="138:1442" data-name="Home indicator" />
      <div className="absolute bg-[var(--pure,white)] h-[298px] left-[14px] overflow-clip rounded-[24px] top-[104px] w-[365px]" data-node-id="138:1443" data-name="Dial">
        <div className="absolute left-[57.5px] size-[250px] top-[24px]" data-node-id="138:1444" data-name="Sleep dial">
          <div className="absolute left-0 size-[250px] top-0" data-node-id="138:1445" data-name="Track">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgTrack} />
          </div>
          <div className="absolute left-0 size-[250px] top-0" data-node-id="138:1447" data-name="Asleep">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAsleep} />
          </div>
          <div className="absolute left-0 size-[250px] top-0" data-node-id="138:1449" data-name="Ticks">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgTicks} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[118px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[50px] whitespace-nowrap" data-node-id="138:1474">
            00
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[187px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[119px] whitespace-nowrap" data-node-id="138:1475">
            06
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[119px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[188px] whitespace-nowrap" data-node-id="138:1476">
            12
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[50px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[119px] whitespace-nowrap" data-node-id="138:1477">
            18
          </p>
          <div className="absolute left-[76.92px] size-[30px] top-[5.09px]" data-node-id="138:1478" data-name="Handle Bedtime">
            <div className="absolute inset-[-13.33%_-20%_-26.67%_-20%]">
              <img alt="" className="block max-w-none size-full" src={imgHandleBedtime} />
            </div>
          </div>
          <div className="absolute left-[83.92px] overflow-clip size-[16px] top-[12.09px]" data-node-id="138:1479" data-name="Icon/moon">
            <div className="absolute inset-[20%_20%_15.46%_15.46%]" data-node-id="138:1480" data-name="Group">
              <div className="absolute inset-[-6.2%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
          <div className="absolute left-[214.91px] size-[30px] top-[143.08px]" data-node-id="138:1482" data-name="Handle Wake">
            <div className="absolute inset-[-13.33%_-20%_-26.67%_-20%]">
              <img alt="" className="block max-w-none size-full" src={imgHandleBedtime} />
            </div>
          </div>
          <div className="absolute left-[221.91px] overflow-clip size-[16px] top-[150.08px]" data-node-id="138:1483" data-name="Icon/sun">
            <div className="absolute inset-[12.5%]" data-node-id="138:1484" data-name="Group">
              <div className="absolute inset-[-5.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup2} />
              </div>
            </div>
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[72px] not-italic text-[30px] text-[color:var(--carbon,#151515)] top-[99px] tracking-[-0.9px] whitespace-nowrap" data-node-id="138:1487">
            8h 20m
          </p>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[125px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-center top-[137px] whitespace-nowrap" data-node-id="138:1488">
            in bed
          </p>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[164px] left-[14px] overflow-clip rounded-[24px] top-[414px] w-[365px]" data-node-id="138:1489" data-name="Group">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="138:1490">
          Bedtime
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="138:1491" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1492" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[290px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="138:1494">
          22:50
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[51px] w-[333px]" data-node-id="138:1495" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="138:1496">
          Wake
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="138:1497" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1498" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[293px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[70px] whitespace-nowrap" data-node-id="138:1500">
          07:10
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[103px] w-[333px]" data-node-id="138:1501" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[115px] whitespace-nowrap" data-node-id="138:1502">
          Wind-down reminder
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[136px] whitespace-nowrap" data-node-id="138:1503">
          60 min before bedtime
        </p>
        <Toggle className="absolute h-[31px] left-[300px] top-[118.5px] w-[51px]" />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[586px] w-[349px]" data-node-id="138:1507">
        Suggested from your sleep need. Drag the handles to change them.
      </p>
    </div>
  );
}