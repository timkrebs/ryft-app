const assetPathPrefix = "https://www.figma.com/api/mcp/asset/cdb7f0b4-89b2-4a86-a767-140c6987ecf1";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgGroup1 = `${assetPathPrefix}/02d91a7831fca04d.svg`;
const imgStateOn = `${assetPathPrefix}/3e1218127ebf8f0b.svg`;
const imgStateOff = `${assetPathPrefix}/2213345b8902d137.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgGroup2 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgClose = `${assetPathPrefix}/3fdf63344a964781.svg`;
const imgGroup3 = `${assetPathPrefix}/0b62ae11e332afcc.svg`;

type CircleButtonProps = {
  className?: string;
  icon?: "Back" | "Plus";
};

function CircleButton({ className, icon = "Back" }: CircleButtonProps) {
  const isPlus = icon === "Plus";
  return (
    <div className={className || "relative size-[40px]"} id={isPlus ? "node-131_649" : "node-131_632"}>
      <div className="absolute left-0 size-[40px] top-0" id={isPlus ? "node-131_650" : "node-131_633"} data-name="Glass">
        <div className="absolute inset-[-40%_-60%_-80%_-60%]">
          <img alt="" className="block max-w-none size-full" src={imgGlass} />
        </div>
      </div>
      {icon === "Back" && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:634" data-name="Icon/left">
          <div className="absolute inset-[20%_40%_20%_30%]" data-node-id="131:635" data-name="Group">
            <div className="absolute inset-[-6.67%_-13.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
      )}
      {isPlus && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:651" data-name="Icon/plus">
          <div className="absolute inset-[20%]" data-node-id="131:652" data-name="Group">
            <div className="absolute inset-[-6.67%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

type ToggleProps = {
  className?: string;
  state?: boolean;
};

function Toggle({ className, state = true }: ToggleProps) {
  const isNotState = !state;
  return (
    <div className={className || "h-[31px] relative w-[51px]"} id={isNotState ? "node-131_727" : "node-131_724"}>
      <div className={`absolute ${isNotState ? "inset-[0_0_-6.45%_-1.96%]" : "inset-[0_-1.96%_-6.45%_0]"}`}>
        <img alt="" className="block max-w-none size-full" src={isNotState ? imgStateOff : imgStateOn} />
      </div>
    </div>
  );
}

export default function JournalAddAHabitDelete() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="242:3671" data-name="Journal · Add a habit · Delete">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="242:3672" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[168px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[64px] whitespace-nowrap" data-node-id="242:3682">
        Journal
      </p>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="242:3683" data-name="Home indicator" />
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[104px] whitespace-nowrap" data-node-id="242:3684">
        Evening questions
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[260px] left-[14px] overflow-clip rounded-[24px] top-[128px] w-[365px]" data-node-id="242:3685" data-name="Evening questions">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="242:3686">
          Caffeine
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[51px] w-[333px]" data-node-id="242:3687" data-name="Hairline" />
        <Toggle className="absolute h-[31px] left-[300px] top-[10.5px] w-[51px]" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="242:3689">
          Alcohol
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[103px] w-[333px]" data-node-id="242:3690" data-name="Hairline" />
        <Toggle className="absolute h-[31px] left-[300px] top-[62.5px] w-[51px]" state={false} />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[121px] whitespace-nowrap" data-node-id="242:3692">
          Late meal
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[155px] w-[333px]" data-node-id="242:3693" data-name="Hairline" />
        <Toggle className="absolute h-[31px] left-[300px] top-[114.5px] w-[51px]" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[173px] whitespace-nowrap" data-node-id="242:3695">
          Stress
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[207px] w-[333px]" data-node-id="242:3696" data-name="Hairline" />
        <Toggle className="absolute h-[31px] left-[300px] top-[166.5px] w-[51px]" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[225px] whitespace-nowrap" data-node-id="242:3698">
          Screen before bed
        </p>
        <Toggle className="absolute h-[31px] left-[300px] top-[218.5px] w-[51px]" state={false} />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[52px] left-[14px] overflow-clip rounded-[24px] top-[408px] w-[365px]" data-node-id="242:3700" data-name="Group">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="242:3701">
          Reminder
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="242:3702" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="242:3703" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[292px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="242:3705">
          21:30
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[468px] w-[349px]" data-node-id="242:3706">
        Skipping a day is fine.
      </p>
      <CircleButton className="absolute left-[337px] size-[40px] top-[54px]" icon="Plus" />
      <a className="absolute bg-[#1515155c] block cursor-pointer h-[852px] left-0 top-0 w-[393px]" data-node-id="242:3712" data-name="Dim" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="242:3673">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="242:3674" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="242:3675" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute backdrop-blur-[15px] bg-[#f2f2f4f0] h-[257px] left-0 overflow-clip rounded-tl-[34px] rounded-tr-[34px] shadow-[0px_-10px_36px_0px_#14141f29] top-[595px] w-[393px]" data-node-id="242:3713" data-name="Delete habit sheet">
        <div className="absolute content-stretch flex flex-col gap-[12px] items-start left-[16px] top-[28px] w-[361px]" data-node-id="242:3722" data-name="Content">
          <div className="content-stretch flex items-start pb-[8px] pl-[6px] pr-[58px] relative shrink-0 w-full" data-node-id="242:3723" data-name="Title">
            <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Semi_Bold'] font-semibold leading-[normal] min-w-px not-italic relative text-[24px] text-[color:var(--carbon,#151515)] tracking-[-0.36px]" data-node-id="242:3724">
              Delete “Sauna”?
            </p>
          </div>
          <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[22px] not-italic relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="242:3725">
            This removes the habit from your Journal.
          </p>
          <a className="bg-[#ff633424] content-stretch cursor-pointer flex h-[56px] items-center justify-center overflow-clip relative rounded-[28px] shrink-0 w-full" data-node-id="242:3726" data-name="Button/Danger">
            <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[16px] text-[color:var(--carbon,#151515)] text-left whitespace-nowrap" data-node-id="242:3727">
              Delete habit
            </p>
          </a>
          <a className="content-stretch cursor-pointer flex h-[44px] items-center justify-center overflow-clip relative rounded-[22px] shrink-0 w-full" data-node-id="242:3728" data-name="Button/Quiet">
            <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[15px] text-[color:var(--muted,#6c6c73)] text-left whitespace-nowrap" data-node-id="242:3729">
              Cancel
            </p>
          </a>
        </div>
        <a className="absolute block cursor-pointer h-[76px] left-0 top-0 w-[393px]" data-node-id="242:3715" data-name="Sheet header">
          <div className="absolute bg-[#1515152e] h-[5px] left-[178.5px] rounded-[2.5px] top-[8px] w-[36px]" data-node-id="I242:3715;131:911" data-name="Grabber" />
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[24px] text-[color:var(--carbon,#151515)] text-left top-[28px] tracking-[-0.36px] whitespace-nowrap" data-node-id="I242:3715;131:912">{` `}</p>
          <div className="absolute left-[335px] size-[36px] top-[28px]" data-node-id="I242:3715;131:913" data-name="Close">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgClose} />
          </div>
          <div className="absolute left-[343px] overflow-clip size-[20px] top-[36px]" data-node-id="I242:3715;131:914" data-name="Icon/x">
            <div className="absolute inset-1/4" data-node-id="I242:3715;131:915" data-name="Group">
              <div className="absolute inset-[-8%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </a>
      </div>
    </div>
  );
}
