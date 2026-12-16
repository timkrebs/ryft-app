const assetPathPrefix = "https://www.figma.com/api/mcp/asset/f8e78889-fda8-4520-8416-a5341dc1972a";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgGroup1 = `${assetPathPrefix}/02d91a7831fca04d.svg`;
const imgStateOn = `${assetPathPrefix}/3e1218127ebf8f0b.svg`;
const imgStateOff = `${assetPathPrefix}/2213345b8902d137.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgGroup2 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgMark = `${assetPathPrefix}/94221c80cb3c204a.svg`;
const imgGroup3 = `${assetPathPrefix}/0dc6409514044605.svg`;
const imgMark1 = `${assetPathPrefix}/99e561ea0cacf3ae.svg`;
const imgGroup4 = `${assetPathPrefix}/b97307802229351b.svg`;
const imgDotBox = `${assetPathPrefix}/a4a7c7b805ec6365.svg`;
const imgClose = `${assetPathPrefix}/3fdf63344a964781.svg`;
const imgGroup5 = `${assetPathPrefix}/0b62ae11e332afcc.svg`;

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

export default function JournalAddAHabitLimit() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="242:3581" data-name="Journal · Add a habit · Limit">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="242:3582" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[168px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[64px] whitespace-nowrap" data-node-id="242:3592">
        Journal
      </p>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="242:3593" data-name="Home indicator" />
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[104px] whitespace-nowrap" data-node-id="242:3594">
        Evening questions
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[260px] left-[14px] overflow-clip rounded-[24px] top-[128px] w-[365px]" data-node-id="242:3595" data-name="Evening questions">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="242:3596">
          Caffeine
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[51px] w-[333px]" data-node-id="242:3597" data-name="Hairline" />
        <Toggle className="absolute h-[31px] left-[300px] top-[10.5px] w-[51px]" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="242:3599">
          Alcohol
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[103px] w-[333px]" data-node-id="242:3600" data-name="Hairline" />
        <Toggle className="absolute h-[31px] left-[300px] top-[62.5px] w-[51px]" state={false} />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[121px] whitespace-nowrap" data-node-id="242:3602">
          Late meal
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[155px] w-[333px]" data-node-id="242:3603" data-name="Hairline" />
        <Toggle className="absolute h-[31px] left-[300px] top-[114.5px] w-[51px]" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[173px] whitespace-nowrap" data-node-id="242:3605">
          Stress
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[207px] w-[333px]" data-node-id="242:3606" data-name="Hairline" />
        <Toggle className="absolute h-[31px] left-[300px] top-[166.5px] w-[51px]" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[225px] whitespace-nowrap" data-node-id="242:3608">
          Screen before bed
        </p>
        <Toggle className="absolute h-[31px] left-[300px] top-[218.5px] w-[51px]" state={false} />
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[52px] left-[14px] overflow-clip rounded-[24px] top-[408px] w-[365px]" data-node-id="242:3610" data-name="Group">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="242:3611">
          Reminder
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="242:3612" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="242:3613" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[292px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="242:3615">
          21:30
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[468px] w-[349px]" data-node-id="242:3616">
        Skipping a day is fine.
      </p>
      <CircleButton className="absolute left-[337px] size-[40px] top-[54px]" icon="Plus" />
      <a className="absolute bg-[#1515155c] block cursor-pointer h-[852px] left-0 top-0 w-[393px]" data-node-id="242:3622" data-name="Dim" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="242:3583">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="242:3584" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="242:3585" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute backdrop-blur-[15px] bg-[#f2f2f4f0] h-[577px] left-0 overflow-clip rounded-tl-[34px] rounded-tr-[34px] shadow-[0px_-10px_36px_0px_#14141f29] top-[275px] w-[393px]" data-node-id="242:3623" data-name="Add a habit sheet">
        <div className="absolute content-stretch flex flex-col gap-[12px] items-start left-[16px] top-[28px] w-[361px]" data-node-id="242:3632" data-name="Content">
          <div className="content-stretch flex items-start pb-[8px] pl-[6px] pr-[58px] relative shrink-0 w-full" data-node-id="242:3633" data-name="Title">
            <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Semi_Bold'] font-semibold leading-[normal] min-w-px not-italic relative text-[24px] text-[color:var(--carbon,#151515)] tracking-[-0.36px]" data-node-id="242:3634">
              Add a habit
            </p>
          </div>
          <div className="h-[60px] relative shrink-0 w-full" data-node-id="242:3635" data-name="Input field">
            <div className="[word-break:break-word] absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[60px] leading-[normal] left-0 not-italic overflow-clip rounded-[18px] top-0 w-[361px] whitespace-nowrap" data-node-id="I242:3635;131:783" data-name="Field">
              <p className="absolute font-['Inter:Medium'] font-medium left-[17px] text-[11px] text-[color:var(--muted,#6c6c73)] top-[9px]" data-node-id="I242:3635;131:784">
                Name
              </p>
              <p className="absolute font-['Inter:Semi_Bold'] font-semibold left-[17px] text-[16px] text-[color:var(--carbon,#151515)] top-[27px]" data-node-id="I242:3635;131:785">
                Sauna
              </p>
            </div>
          </div>
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] min-w-full not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-[min-content]" data-node-id="242:3639">
            Answer
          </p>
          <div className="h-[56px] relative shrink-0 w-[361px]" data-node-id="242:3640" data-name="Select row">
            <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I242:3640;131:742" data-name="Row">
              <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[16.5px] whitespace-nowrap" data-node-id="I242:3640;131:743">
                Yes or no
              </p>
              <div className="absolute left-[317.5px] size-[24px] top-[14.5px]" data-node-id="I242:3640;131:744" data-name="Mark">
                <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMark} />
              </div>
              <div className="absolute left-[321.5px] overflow-clip size-[16px] top-[18.5px]" data-node-id="I242:3640;131:745" data-name="Icon/check">
                <div className="absolute inset-[27.5%_20%]" data-node-id="I242:3640;131:746" data-name="Group">
                  <div className="absolute inset-[-12.22%_-9.17%]">
                    <img alt="" className="block max-w-none size-full" src={imgGroup3} />
                  </div>
                </div>
              </div>
            </div>
          </div>
          <div className="h-[56px] relative shrink-0 w-[361px]" data-node-id="242:3647" data-name="Select row">
            <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I242:3647;131:733" data-name="Row">
              <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="I242:3647;131:734">
                Count
              </p>
              <div className="absolute left-[318px] size-[24px] top-[15px]" data-node-id="I242:3647;131:735" data-name="Mark">
                <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMark1} />
              </div>
            </div>
          </div>
          <div className="h-[56px] relative shrink-0 w-[361px]" data-node-id="242:3651" data-name="Select row">
            <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I242:3651;131:733" data-name="Row">
              <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="I242:3651;131:734">
                Time
              </p>
              <div className="absolute left-[318px] size-[24px] top-[15px]" data-node-id="I242:3651;131:735" data-name="Mark">
                <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMark1} />
              </div>
            </div>
          </div>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col items-start overflow-clip relative rounded-[24px] shrink-0 w-full" data-node-id="242:3655" data-name="Category">
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[15px] relative shrink-0 w-full" data-node-id="242:3656" data-name="List row">
              <div className="content-stretch flex flex-[1_0_0] flex-col items-start min-w-px relative" data-node-id="242:3657" data-name="Text">
                <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="242:3658">
                  Category
                </p>
              </div>
              <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--muted,#6c6c73)] whitespace-nowrap" data-node-id="242:3659">
                Lifestyle
              </p>
              <div className="overflow-clip relative shrink-0 size-[18px]" data-node-id="242:3660" data-name="Icon/right">
                <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="242:3661" data-name="Group">
                  <div className="absolute inset-[-6.67%_-13.33%]">
                    <img alt="" className="block max-w-none size-full" src={imgGroup4} />
                  </div>
                </div>
              </div>
            </div>
          </div>
          <div className="content-stretch flex gap-[8px] items-start pl-[8px] relative shrink-0 w-full" data-node-id="242:3663" data-name="State line">
            <div className="h-[18px] relative shrink-0 w-[6px]" data-node-id="242:3664" data-name="Dot box">
              <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDotBox} />
            </div>
            <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Medium'] font-medium leading-[normal] min-w-px not-italic relative text-[14px] text-[color:var(--carbon,#151515)]" data-node-id="242:3666">
              You’ve reached the limit of 10 habits of your own. Delete one to add another.
            </p>
          </div>
          <div className="bg-[var(--volt,#d1fa38)] content-stretch flex h-[56px] items-center justify-center opacity-40 overflow-clip relative rounded-[28px] shrink-0 w-full" data-node-id="242:3667" data-name="Button/Primary">
            <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[16px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="242:3668">
              Add
            </p>
          </div>
        </div>
        <a className="absolute block cursor-pointer h-[76px] left-0 top-0 w-[393px]" data-node-id="242:3625" data-name="Sheet header">
          <div className="absolute bg-[#1515152e] h-[5px] left-[178.5px] rounded-[2.5px] top-[8px] w-[36px]" data-node-id="I242:3625;131:911" data-name="Grabber" />
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[24px] text-[color:var(--carbon,#151515)] text-left top-[28px] tracking-[-0.36px] whitespace-nowrap" data-node-id="I242:3625;131:912">{` `}</p>
          <div className="absolute left-[335px] size-[36px] top-[28px]" data-node-id="I242:3625;131:913" data-name="Close">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgClose} />
          </div>
          <div className="absolute left-[343px] overflow-clip size-[20px] top-[36px]" data-node-id="I242:3625;131:914" data-name="Icon/x">
            <div className="absolute inset-1/4" data-node-id="I242:3625;131:915" data-name="Group">
              <div className="absolute inset-[-8%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </a>
      </div>
    </div>
  );
}
