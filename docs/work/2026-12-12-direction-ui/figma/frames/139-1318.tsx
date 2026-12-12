const assetPathPrefix = "https://www.figma.com/api/mcp/asset/6e4be13c-df17-4107-be5f-30573be5897b";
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

export default function NoDeviceMorningCheckIn() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="139:1318" data-name="No device · Morning check-in">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="139:1319" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="139:1320">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="139:1321" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="139:1322" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[22px] not-italic text-[28px] text-[color:var(--carbon,#151515)] top-[112px] tracking-[-0.56px] whitespace-nowrap" data-node-id="139:1334">
        Morning check-in
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[22px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[152px] w-[349px]" data-node-id="139:1335">
        Your answers give today a number instead of a range.
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[226px] whitespace-nowrap" data-node-id="139:1336">
        How did you sleep?
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[52px] left-[16px] overflow-clip rounded-[16px] top-[258px] w-[65px]" data-node-id="139:1337" data-name="Step 1">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[28px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[15px] whitespace-nowrap" data-node-id="139:1338">
          1
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[52px] left-[89px] overflow-clip rounded-[16px] top-[258px] w-[65px]" data-node-id="139:1339" data-name="Step 2">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[27px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[15px] whitespace-nowrap" data-node-id="139:1340">
          2
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[52px] left-[162px] overflow-clip rounded-[16px] top-[258px] w-[65px]" data-node-id="139:1341" data-name="Step 3">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[27px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[15px] whitespace-nowrap" data-node-id="139:1342">
          3
        </p>
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[52px] left-[235px] overflow-clip rounded-[16px] top-[258px] w-[65px]" data-node-id="139:1343" data-name="Step 4">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[27px] not-italic text-[18px] text-[color:var(--pure,white)] top-[15px] whitespace-nowrap" data-node-id="139:1344">
          4
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[52px] left-[308px] overflow-clip rounded-[16px] top-[258px] w-[65px]" data-node-id="139:1345" data-name="Step 5">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[27px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[15px] whitespace-nowrap" data-node-id="139:1346">
          5
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[318px] whitespace-nowrap" data-node-id="139:1347">
        Poorly
      </p>
      <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[371px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[318px] whitespace-nowrap" data-node-id="139:1348">
        Very well
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[362px] whitespace-nowrap" data-node-id="139:1349">
        How rested do you feel?
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[52px] left-[16px] overflow-clip rounded-[16px] top-[394px] w-[65px]" data-node-id="139:1350" data-name="Step 1">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[28px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[15px] whitespace-nowrap" data-node-id="139:1351">
          1
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[52px] left-[89px] overflow-clip rounded-[16px] top-[394px] w-[65px]" data-node-id="139:1352" data-name="Step 2">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[27px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[15px] whitespace-nowrap" data-node-id="139:1353">
          2
        </p>
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[52px] left-[162px] overflow-clip rounded-[16px] top-[394px] w-[65px]" data-node-id="139:1354" data-name="Step 3">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[27px] not-italic text-[18px] text-[color:var(--pure,white)] top-[15px] whitespace-nowrap" data-node-id="139:1355">
          3
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[52px] left-[235px] overflow-clip rounded-[16px] top-[394px] w-[65px]" data-node-id="139:1356" data-name="Step 4">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[27px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[15px] whitespace-nowrap" data-node-id="139:1357">
          4
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[52px] left-[308px] overflow-clip rounded-[16px] top-[394px] w-[65px]" data-node-id="139:1358" data-name="Step 5">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[27px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[15px] whitespace-nowrap" data-node-id="139:1359">
          5
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[454px] whitespace-nowrap" data-node-id="139:1360">
        Drained
      </p>
      <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[371px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[454px] whitespace-nowrap" data-node-id="139:1361">
        Fresh
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[498px] whitespace-nowrap" data-node-id="139:1362">
        Any muscle soreness?
      </p>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[40px] left-[16px] overflow-clip rounded-[20px] top-[530px] w-[64px]" data-node-id="139:1363" data-name="Chip None">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[31px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[11px] whitespace-nowrap" data-node-id="139:1364">
          None
        </p>
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[40px] left-[88px] overflow-clip rounded-[20px] top-[530px] w-[71px]" data-node-id="139:1365" data-name="Chip A little">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[35.5px] not-italic text-[14px] text-[color:var(--pure,white)] text-center top-[12px] whitespace-nowrap" data-node-id="139:1366">
          A little
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[40px] left-[167px] overflow-clip rounded-[20px] top-[530px] w-[59px]" data-node-id="139:1367" data-name="Chip A lot">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[28.5px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[11px] whitespace-nowrap" data-node-id="139:1368">
          A lot
        </p>
      </div>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[714px] w-[361px]" data-node-id="139:1369" data-name="CTA">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I139:1369;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I139:1369;131:621">
            Save check-in
          </p>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[44px] left-[16px] top-[774px] w-[361px]" data-node-id="139:1372" data-name="Quiet">
        <div className="absolute h-[44px] left-0 overflow-clip rounded-[22px] top-0 w-[361px]" data-node-id="I139:1372;131:629" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[180.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[13px] w-[361px]" data-node-id="I139:1372;131:630">
            Skip today
          </p>
        </div>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="139:1375" data-name="Home indicator" />
    </div>
  );
}