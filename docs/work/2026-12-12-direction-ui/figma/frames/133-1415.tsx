const assetPathPrefix = "https://www.figma.com/api/mcp/asset/d00ecc0f-ae46-471b-b62a-7aa29dd42637";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;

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

export default function Effort() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="133:1415" data-name="Effort">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="133:1416" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="133:1417">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="133:1418" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="133:1419" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[128px] tracking-[-0.56px] w-[329px]" data-node-id="133:1431">
        How hard was it?
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[172px] w-[313px]" data-node-id="133:1432">
        Strength · Upper Body · 55 min
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[181px] not-italic text-[52px] text-[color:var(--carbon,#151515)] top-[262px] tracking-[-1.56px] whitespace-nowrap" data-node-id="133:1433">
        7
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[326px] whitespace-nowrap" data-node-id="133:1434">
        of 10
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[196.5px] not-italic text-[24px] text-[color:var(--carbon,#151515)] text-center top-[372px] tracking-[-0.36px] whitespace-nowrap" data-node-id="133:1435">
        Hard
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[408px] w-[313px]" data-node-id="133:1436">
        Heavy breathing. Short sentences only.
      </p>
      <div className="absolute h-[76px] left-[32px] top-[482px] w-[329px]" data-node-id="133:1437" data-name="Effort scale">
        <div className="absolute bg-[#ff633440] h-[44px] left-0 rounded-[9px] top-[20px] w-[28px]" data-node-id="133:1438" data-name="Step 1" />
        <div className="absolute bg-[#ff63345c] h-[44px] left-[33.4px] rounded-[9px] top-[20px] w-[28px]" data-node-id="133:1439" data-name="Step 2" />
        <div className="absolute bg-[#ff633478] h-[44px] left-[66.8px] rounded-[9px] top-[20px] w-[28px]" data-node-id="133:1440" data-name="Step 3" />
        <div className="absolute bg-[#ff633494] h-[44px] left-[100.2px] rounded-[9px] top-[20px] w-[28px]" data-node-id="133:1441" data-name="Step 4" />
        <div className="absolute bg-[#ff6334b0] h-[44px] left-[133.6px] rounded-[9px] top-[20px] w-[28px]" data-node-id="133:1442" data-name="Step 5" />
        <div className="absolute bg-[#ff6334cc] h-[44px] left-[167px] rounded-[9px] top-[20px] w-[28px]" data-node-id="133:1443" data-name="Step 6" />
        <div className="absolute bg-[#ff6334e8] border-2 border-[var(--carbon,#151515)] border-solid h-[64px] left-[200.4px] rounded-[9px] top-0 w-[28px]" data-node-id="133:1444" data-name="Step 7" />
        <div className="absolute bg-[var(--pure,white)] h-[44px] left-[233.8px] rounded-[9px] top-[20px] w-[28px]" data-node-id="133:1445" data-name="Step 8" />
        <div className="absolute bg-[var(--pure,white)] h-[44px] left-[267.2px] rounded-[9px] top-[20px] w-[28px]" data-node-id="133:1446" data-name="Step 9" />
        <div className="absolute bg-[var(--pure,white)] h-[44px] left-[300.6px] rounded-[9px] top-[20px] w-[28px]" data-node-id="133:1447" data-name="Step 10" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[10px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[72px] whitespace-nowrap" data-node-id="133:1448">
          1
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[315px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[72px] whitespace-nowrap" data-node-id="133:1449">
          10
        </p>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[197px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-center top-[594px] whitespace-nowrap" data-node-id="133:1450">
        Drag to change
      </p>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[714px] w-[361px]" data-node-id="133:1451" data-name="CTA">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I133:1451;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I133:1451;131:621">
            Save
          </p>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[44px] left-[16px] top-[774px] w-[361px]" data-node-id="133:1454" data-name="Quiet">
        <div className="absolute h-[44px] left-0 overflow-clip rounded-[22px] top-0 w-[361px]" data-node-id="I133:1454;131:629" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[180.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[13px] w-[361px]" data-node-id="I133:1454;131:630">
            Skip
          </p>
        </div>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="133:1457" data-name="Home indicator" />
    </div>
  );
}