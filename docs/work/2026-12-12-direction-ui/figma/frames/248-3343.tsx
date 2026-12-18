const assetPathPrefix = "https://www.figma.com/api/mcp/asset/a344dd4c-03d9-4820-b7aa-63b40c1dbbf9";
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

export default function JournalDayEarlierDay() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="248:3343" data-name="Journal · Day · Earlier day">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="248:3344" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="248:3345">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="248:3346" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="248:3347" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="248:3354">
        Journal
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[22px] not-italic text-[28px] text-[color:var(--carbon,#151515)] top-[106px] tracking-[-0.56px] whitespace-nowrap" data-node-id="248:3355">
        How was Thursday?
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[22px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[146px] w-[345px]" data-node-id="248:3356">
        Your answers show what changes your mornings.
      </p>
      <a className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid content-stretch cursor-pointer flex gap-[6px] h-[36px] items-center left-[14px] overflow-clip px-[14px] rounded-[18px] top-[202px]" data-node-id="248:3357" data-name="Day">
        <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="248:3358" data-name="Icon/calendar">
          <div className="absolute inset-[15%_17.5%_17.5%_17.5%]" data-node-id="248:3359" data-name="Group">
            <div className="absolute inset-[-5.93%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] text-left whitespace-nowrap" data-node-id="248:3362">
          Thu, Dec 10
        </p>
        <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="248:3363" data-name="Icon/down">
          <div className="absolute bottom-[35%] left-1/4 right-1/4 top-[40%]" data-node-id="248:3364" data-name="Group">
            <div className="absolute inset-[-16%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[336px] left-[14px] overflow-clip rounded-[24px] top-[250px] w-[365px]" data-node-id="248:3366" data-name="Habits">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[19px] whitespace-nowrap" data-node-id="248:3367">
          Alcohol
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[245px] overflow-clip rounded-[16px] top-[12px] w-[104px]" data-node-id="248:3368" data-name="Yes or no">
          <div className="absolute bg-[var(--pure,white)] h-[26px] left-[53px] rounded-[13px] shadow-[0px_1px_4px_0px_#14141f1a] top-[3px] w-[48px]" data-node-id="248:3369" data-name="Active" />
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[27px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3370">
            No
          </p>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[77.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3371">
            Yes
          </p>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[55px] w-[333px]" data-node-id="248:3372" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[75px] whitespace-nowrap" data-node-id="248:3373">
          Caffeine
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[245px] overflow-clip rounded-[16px] size-[32px] top-[68px]" data-node-id="248:3374" data-name="Less">
          <div className="absolute bg-[var(--carbon,#151515)] h-[2px] left-[10px] rounded-[1px] top-[15px] w-[12px]" data-node-id="248:3375" data-name="Minus" />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[297px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[75px] whitespace-nowrap" data-node-id="248:3376">
          2
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[317px] overflow-clip rounded-[16px] size-[32px] top-[68px]" data-node-id="248:3377" data-name="More">
          <div className="absolute left-[8px] overflow-clip size-[16px] top-[8px]" data-node-id="248:3378" data-name="Icon/plus">
            <div className="absolute inset-[20%]" data-node-id="248:3379" data-name="Group">
              <div className="absolute inset-[-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[111px] w-[333px]" data-node-id="248:3381" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[131px] whitespace-nowrap" data-node-id="248:3382">
          Last caffeine
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[277px] overflow-clip rounded-[16px] top-[124px] w-[72px]" data-node-id="248:3383" data-name="Time">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36.5px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3384">
            14:30
          </p>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[167px] w-[333px]" data-node-id="248:3385" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[187px] whitespace-nowrap" data-node-id="248:3386">
          Late meal
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[245px] overflow-clip rounded-[16px] top-[180px] w-[104px]" data-node-id="248:3387" data-name="Yes or no">
          <div className="absolute bg-[var(--pure,white)] h-[26px] left-[3px] rounded-[13px] shadow-[0px_1px_4px_0px_#14141f1a] top-[3px] w-[48px]" data-node-id="248:3388" data-name="Active" />
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[27px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3389">
            No
          </p>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[77.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3390">
            Yes
          </p>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[223px] w-[333px]" data-node-id="248:3391" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[243px] whitespace-nowrap" data-node-id="248:3392">
          Stress
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[245px] overflow-clip rounded-[16px] top-[236px] w-[104px]" data-node-id="248:3393" data-name="Yes or no">
          <div className="absolute bg-[var(--pure,white)] h-[26px] left-[53px] rounded-[13px] shadow-[0px_1px_4px_0px_#14141f1a] top-[3px] w-[48px]" data-node-id="248:3394" data-name="Active" />
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[27px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3395">
            No
          </p>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[77.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3396">
            Yes
          </p>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[279px] w-[333px]" data-node-id="248:3397" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[299px] whitespace-nowrap" data-node-id="248:3398">
          Screen before bed
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[245px] overflow-clip rounded-[16px] top-[292px] w-[104px]" data-node-id="248:3399" data-name="Yes or no">
          <div className="absolute bg-[var(--pure,white)] h-[26px] left-[3px] rounded-[13px] shadow-[0px_1px_4px_0px_#14141f1a] top-[3px] w-[48px]" data-node-id="248:3400" data-name="Active" />
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[27px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3401">
            No
          </p>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[77.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3402">
            Yes
          </p>
        </div>
      </div>
      <a className="absolute content-stretch cursor-pointer flex gap-[6px] items-center left-[22px] top-[600px]" data-node-id="248:3403" data-name="Choose habits">
        <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="248:3404" data-name="Icon/sliders">
          <div className="absolute inset-[20%]" data-node-id="248:3405" data-name="Group">
            <div className="absolute inset-[-6.67%_-6.67%_-6.66%_-6.67%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup4} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] text-left whitespace-nowrap" data-node-id="248:3409">
          Choose habits
        </p>
      </a>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[714px] w-[361px]" data-node-id="248:3410" data-name="Button/Primary">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I248:3410;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I248:3410;131:621">
            Save
          </p>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[44px] left-[16px] top-[774px] w-[361px]" data-node-id="248:3411" data-name="Button/Quiet">
        <div className="absolute h-[44px] left-0 overflow-clip rounded-[22px] top-0 w-[361px]" data-node-id="I248:3411;131:629" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[180.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[13px] w-[361px]" data-node-id="I248:3411;131:630">
            Skip today
          </p>
        </div>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="248:3412" data-name="Home indicator" />
    </div>
  );
}
