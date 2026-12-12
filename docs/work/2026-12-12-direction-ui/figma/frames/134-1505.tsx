const assetPathPrefix = "https://www.figma.com/api/mcp/asset/8ed0fcb7-e265-4f71-9e7d-fd6fea240f0d";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/53de21d12cb0de87.svg`;
const imgGroup2 = `${assetPathPrefix}/922db932a8ff6ccf.svg`;
const imgGroup3 = `${assetPathPrefix}/27154097a48f88b2.svg`;
const imgGroup4 = `${assetPathPrefix}/c6c4fe9afa92de0d.svg`;
const imgGroup5 = `${assetPathPrefix}/38c1c320cc8ac126.svg`;
const imgMark = `${assetPathPrefix}/f5c6e39246c90175.svg`;
const imgGroup6 = `${assetPathPrefix}/b035c6d25ba29e26.svg`;
const imgMark1 = `${assetPathPrefix}/5f57bf428bb0134c.svg`;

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

export default function RyftPlus() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="134:1505" data-name="RYFT Plus">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="134:1506" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="134:1507">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="134:1508" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="134:1509" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[28px] left-[149px] overflow-clip rounded-[14px] top-[104px] w-[95px]" data-node-id="134:1521" data-name="Plus chip">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[13px] text-[color:var(--volt,#d1fa38)] top-[6px] whitespace-nowrap" data-node-id="134:1522">
          RYFT Plus
        </p>
      </div>
      <div className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[0] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[146px] tracking-[-0.56px] w-[329px]" data-node-id="134:1523">
        <p className="leading-[34px] mb-0">Your coach, on top</p>
        <p className="leading-[34px]">of your data</p>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[222px] w-[313px]" data-node-id="134:1524">
        Everything you see today stays free. Plus adds the words and the week ahead.
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[240px] left-[16px] overflow-clip rounded-[24px] top-[284px] w-[361px]" data-node-id="134:1525" data-name="What Plus adds">
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[15px]" data-node-id="134:1526" data-name="Icon/sparkle">
          <div className="absolute inset-[15%_12.5%_17.5%_17.5%]" data-node-id="134:1527" data-name="Group">
            <div className="absolute inset-[-5.93%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[7px] whitespace-nowrap" data-node-id="134:1530">
          Coach note
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[48px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[26px] whitespace-nowrap" data-node-id="134:1531">
          Two or three sentences on your day. Written by AI.
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[48px] top-[47px] w-[297px]" data-node-id="134:1532" data-name="Hairline" />
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[63px]" data-node-id="134:1533" data-name="Icon/calendar">
          <div className="absolute inset-[15%_17.5%_17.5%_17.5%]" data-node-id="134:1534" data-name="Group">
            <div className="absolute inset-[-5.93%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[55px] whitespace-nowrap" data-node-id="134:1537">
          Weekly review
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[48px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[74px] whitespace-nowrap" data-node-id="134:1538">
          What changed, and why.
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[48px] top-[95px] w-[297px]" data-node-id="134:1539" data-name="Hairline" />
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[111px]" data-node-id="134:1540" data-name="Icon/chart">
          <div className="absolute inset-[20%]" data-node-id="134:1541" data-name="Group">
            <div className="absolute inset-[-6.67%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[103px] whitespace-nowrap" data-node-id="134:1543">
          The week ahead
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[48px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[122px] whitespace-nowrap" data-node-id="134:1544">
          Proposals you accept or decline.
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[48px] top-[143px] w-[297px]" data-node-id="134:1545" data-name="Hairline" />
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[159px]" data-node-id="134:1546" data-name="Icon/chat">
          <div className="absolute inset-[20%]" data-node-id="134:1547" data-name="Group">
            <div className="absolute inset-[-6.67%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup4} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[151px] whitespace-nowrap" data-node-id="134:1549">
          Ask
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[48px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[170px] whitespace-nowrap" data-node-id="134:1550">
          Questions about your own numbers.
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[48px] top-[191px] w-[297px]" data-node-id="134:1551" data-name="Hairline" />
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[207px]" data-node-id="134:1552" data-name="Icon/camera">
          <div className="absolute inset-[20%_15%]" data-node-id="134:1553" data-name="Group">
            <div className="absolute inset-[-6.67%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup5} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[199px] whitespace-nowrap" data-node-id="134:1556">
          Meal capture
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[48px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[218px] whitespace-nowrap" data-node-id="134:1557">
          Log a meal from a photo.
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[72px] left-[16px] overflow-clip rounded-[20px] top-[536px] w-[176px]" data-node-id="134:1558" data-name="Plan Yearly">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14.5px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[12.5px] whitespace-nowrap" data-node-id="134:1559">
          Yearly
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[14.5px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[38.5px] whitespace-nowrap" data-node-id="134:1560">
          Price at launch
        </p>
        <div className="absolute left-[136.5px] size-[22px] top-[12.5px]" data-node-id="134:1561" data-name="Mark">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMark} />
        </div>
        <div className="absolute left-[140.5px] overflow-clip size-[14px] top-[16.5px]" data-node-id="134:1562" data-name="Icon/check">
          <div className="absolute inset-[27.5%_20%]" data-node-id="134:1563" data-name="Group">
            <div className="absolute inset-[-12.22%_-9.17%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup6} />
            </div>
          </div>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[72px] left-[201px] overflow-clip rounded-[20px] top-[536px] w-[176px]" data-node-id="134:1565" data-name="Plan Monthly">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[15px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[13px] whitespace-nowrap" data-node-id="134:1566">
          Monthly
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[15px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[39px] whitespace-nowrap" data-node-id="134:1567">
          Price at launch
        </p>
        <div className="absolute left-[137px] size-[22px] top-[13px]" data-node-id="134:1568" data-name="Mark">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMark1} />
        </div>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-center top-[626px] w-[313px]" data-node-id="134:1569">
        Renews until cancelled. Terms · Privacy Policy
      </p>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[714px] w-[361px]" data-node-id="134:1570" data-name="CTA">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I134:1570;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I134:1570;131:621">
            Continue
          </p>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[44px] left-[16px] top-[774px] w-[361px]" data-node-id="134:1573" data-name="Quiet">
        <div className="absolute h-[44px] left-0 overflow-clip rounded-[22px] top-0 w-[361px]" data-node-id="I134:1573;131:629" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[180.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[13px] w-[361px]" data-node-id="I134:1573;131:630">
            Restore purchases
          </p>
        </div>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="134:1576" data-name="Home indicator" />
    </div>
  );
}