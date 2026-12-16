const assetPathPrefix = "https://www.figma.com/api/mcp/asset/d62d89ac-30a9-4713-9a09-c4b678e7d645";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/25ad3d0f502a7c77.svg`;
const imgGroup2 = `${assetPathPrefix}/b4f39bdddf488ccf.svg`;
const imgGroup3 = `${assetPathPrefix}/65432caf2283bd3a.svg`;
const imgGroup4 = `${assetPathPrefix}/4ea7c504a09f5ead.svg`;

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

export default function JournalOffline() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="248:3428" data-name="Journal · Offline">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="248:3429" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="248:3430">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="248:3431" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="248:3432" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="248:3439">
        Journal
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[22px] not-italic text-[28px] text-[color:var(--carbon,#151515)] top-[106px] tracking-[-0.56px] whitespace-nowrap" data-node-id="248:3440">
        How was yesterday?
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[22px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[146px] w-[345px]" data-node-id="248:3441">
        Your answers show what changes your mornings.
      </p>
      <a className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid content-stretch cursor-pointer flex gap-[6px] h-[36px] items-center left-[14px] overflow-clip px-[14px] rounded-[18px] top-[202px]" data-node-id="248:3442" data-name="Day">
        <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="248:3443" data-name="Icon/calendar">
          <div className="absolute inset-[15%_17.5%_17.5%_17.5%]" data-node-id="248:3444" data-name="Group">
            <div className="absolute inset-[-5.93%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] text-left whitespace-nowrap" data-node-id="248:3447">
          Fri, Dec 11
        </p>
        <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="248:3448" data-name="Icon/down">
          <div className="absolute bottom-[35%] left-1/4 right-1/4 top-[40%]" data-node-id="248:3449" data-name="Group">
            <div className="absolute inset-[-16%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[336px] left-[14px] overflow-clip rounded-[24px] top-[250px] w-[365px]" data-node-id="248:3451" data-name="Habits">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[19px] whitespace-nowrap" data-node-id="248:3452">
          Alcohol
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[245px] overflow-clip rounded-[16px] top-[12px] w-[104px]" data-node-id="248:3453" data-name="Yes or no">
          <div className="absolute bg-[var(--pure,white)] h-[26px] left-[53px] rounded-[13px] shadow-[0px_1px_4px_0px_#14141f1a] top-[3px] w-[48px]" data-node-id="248:3454" data-name="Active" />
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[27px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3455">
            No
          </p>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[77.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3456">
            Yes
          </p>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[55px] w-[333px]" data-node-id="248:3457" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[75px] whitespace-nowrap" data-node-id="248:3458">
          Caffeine
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[245px] overflow-clip rounded-[16px] size-[32px] top-[68px]" data-node-id="248:3459" data-name="Less">
          <div className="absolute bg-[var(--carbon,#151515)] h-[2px] left-[10px] rounded-[1px] top-[15px] w-[12px]" data-node-id="248:3460" data-name="Minus" />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[297px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[75px] whitespace-nowrap" data-node-id="248:3461">
          2
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[317px] overflow-clip rounded-[16px] size-[32px] top-[68px]" data-node-id="248:3462" data-name="More">
          <div className="absolute left-[8px] overflow-clip size-[16px] top-[8px]" data-node-id="248:3463" data-name="Icon/plus">
            <div className="absolute inset-[20%]" data-node-id="248:3464" data-name="Group">
              <div className="absolute inset-[-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[111px] w-[333px]" data-node-id="248:3466" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[131px] whitespace-nowrap" data-node-id="248:3467">
          Last caffeine
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[277px] overflow-clip rounded-[16px] top-[124px] w-[72px]" data-node-id="248:3468" data-name="Time">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36.5px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3469">
            14:30
          </p>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[167px] w-[333px]" data-node-id="248:3470" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[187px] whitespace-nowrap" data-node-id="248:3471">
          Late meal
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[245px] overflow-clip rounded-[16px] top-[180px] w-[104px]" data-node-id="248:3472" data-name="Yes or no">
          <div className="absolute bg-[var(--pure,white)] h-[26px] left-[3px] rounded-[13px] shadow-[0px_1px_4px_0px_#14141f1a] top-[3px] w-[48px]" data-node-id="248:3473" data-name="Active" />
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[27px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3474">
            No
          </p>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[77.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3475">
            Yes
          </p>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[223px] w-[333px]" data-node-id="248:3476" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[243px] whitespace-nowrap" data-node-id="248:3477">
          Stress
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[245px] overflow-clip rounded-[16px] top-[236px] w-[104px]" data-node-id="248:3478" data-name="Yes or no">
          <div className="absolute bg-[var(--pure,white)] h-[26px] left-[53px] rounded-[13px] shadow-[0px_1px_4px_0px_#14141f1a] top-[3px] w-[48px]" data-node-id="248:3479" data-name="Active" />
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[27px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3480">
            No
          </p>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[77.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3481">
            Yes
          </p>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[279px] w-[333px]" data-node-id="248:3482" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[299px] whitespace-nowrap" data-node-id="248:3483">
          Screen before bed
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[245px] overflow-clip rounded-[16px] top-[292px] w-[104px]" data-node-id="248:3484" data-name="Yes or no">
          <div className="absolute bg-[var(--pure,white)] h-[26px] left-[3px] rounded-[13px] shadow-[0px_1px_4px_0px_#14141f1a] top-[3px] w-[48px]" data-node-id="248:3485" data-name="Active" />
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[27px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3486">
            No
          </p>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[77.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3487">
            Yes
          </p>
        </div>
      </div>
      <a className="absolute content-stretch cursor-pointer flex gap-[6px] items-center left-[22px] top-[600px]" data-node-id="248:3488" data-name="Choose habits">
        <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="248:3489" data-name="Icon/sliders">
          <div className="absolute inset-[20%]" data-node-id="248:3490" data-name="Group">
            <div className="absolute inset-[-6.67%_-6.67%_-6.66%_-6.67%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup4} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] text-left whitespace-nowrap" data-node-id="248:3494">
          Choose habits
        </p>
      </a>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] opacity-40 top-[714px] w-[361px]" data-node-id="248:3495" data-name="Button/Primary">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I248:3495;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I248:3495;131:621">
            Save
          </p>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[44px] left-[16px] top-[774px] w-[361px]" data-node-id="248:3496" data-name="Button/Quiet">
        <div className="absolute h-[44px] left-0 overflow-clip rounded-[22px] top-0 w-[361px]" data-node-id="I248:3496;131:629" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[180.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[13px] w-[361px]" data-node-id="I248:3496;131:630">
            Skip today
          </p>
        </div>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="248:3497" data-name="Home indicator" />
      <div className="absolute content-stretch flex flex-col items-start left-[22px] top-[628px] w-[349px]" data-node-id="248:3507" data-name="Notice">
        <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[normal] not-italic relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="248:3508">
          Offline. You can save once you’re back online.
        </p>
      </div>
    </div>
  );
}
