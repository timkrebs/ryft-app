const assetPathPrefix = "https://www.figma.com/api/mcp/asset/6070146c-0b34-4f18-a914-e66b2bf8535e";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgGroup1 = `${assetPathPrefix}/25ad3d0f502a7c77.svg`;
const imgGroup2 = `${assetPathPrefix}/b4f39bdddf488ccf.svg`;
const imgGroup3 = `${assetPathPrefix}/65432caf2283bd3a.svg`;
const imgGroup4 = `${assetPathPrefix}/4ea7c504a09f5ead.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup5 = `${assetPathPrefix}/8cc0c1051a35f730.svg`;
const imgClose = `${assetPathPrefix}/3fdf63344a964781.svg`;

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

export default function JournalDay() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="248:3213" data-name="Journal · Day">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="248:3214" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="248:3224">
        Journal
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[22px] not-italic text-[28px] text-[color:var(--carbon,#151515)] top-[106px] tracking-[-0.56px] whitespace-nowrap" data-node-id="248:3225">
        How was yesterday?
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[22px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[146px] w-[345px]" data-node-id="248:3226">
        Your answers show what changes your mornings.
      </p>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid content-stretch flex gap-[6px] h-[36px] items-center left-[14px] overflow-clip px-[14px] rounded-[18px] top-[202px]" data-node-id="248:3227" data-name="Day">
        <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="248:3228" data-name="Icon/calendar">
          <div className="absolute inset-[15%_17.5%_17.5%_17.5%]" data-node-id="248:3229" data-name="Group">
            <div className="absolute inset-[-5.93%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="248:3232">
          Fri, Dec 11
        </p>
        <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="248:3233" data-name="Icon/down">
          <div className="absolute bottom-[35%] left-1/4 right-1/4 top-[40%]" data-node-id="248:3234" data-name="Group">
            <div className="absolute inset-[-16%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[336px] left-[14px] overflow-clip rounded-[24px] top-[250px] w-[365px]" data-node-id="248:3236" data-name="Habits">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[19px] whitespace-nowrap" data-node-id="248:3237">
          Alcohol
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[245px] overflow-clip rounded-[16px] top-[12px] w-[104px]" data-node-id="248:3238" data-name="Yes or no">
          <div className="absolute bg-[var(--pure,white)] h-[26px] left-[53px] rounded-[13px] shadow-[0px_1px_4px_0px_#14141f1a] top-[3px] w-[48px]" data-node-id="248:3239" data-name="Active" />
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[27px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3240">
            No
          </p>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[77.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3241">
            Yes
          </p>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[55px] w-[333px]" data-node-id="248:3242" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[75px] whitespace-nowrap" data-node-id="248:3243">
          Caffeine
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[245px] overflow-clip rounded-[16px] size-[32px] top-[68px]" data-node-id="248:3244" data-name="Less">
          <div className="absolute bg-[var(--carbon,#151515)] h-[2px] left-[10px] rounded-[1px] top-[15px] w-[12px]" data-node-id="248:3245" data-name="Minus" />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[297px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[75px] whitespace-nowrap" data-node-id="248:3246">
          2
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[317px] overflow-clip rounded-[16px] size-[32px] top-[68px]" data-node-id="248:3247" data-name="More">
          <div className="absolute left-[8px] overflow-clip size-[16px] top-[8px]" data-node-id="248:3248" data-name="Icon/plus">
            <div className="absolute inset-[20%]" data-node-id="248:3249" data-name="Group">
              <div className="absolute inset-[-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[111px] w-[333px]" data-node-id="248:3251" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[131px] whitespace-nowrap" data-node-id="248:3252">
          Last caffeine
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[277px] overflow-clip rounded-[16px] top-[124px] w-[72px]" data-node-id="248:3253" data-name="Time">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36.5px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3254">
            14:30
          </p>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[167px] w-[333px]" data-node-id="248:3255" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[187px] whitespace-nowrap" data-node-id="248:3256">
          Late meal
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[245px] overflow-clip rounded-[16px] top-[180px] w-[104px]" data-node-id="248:3257" data-name="Yes or no">
          <div className="absolute bg-[var(--pure,white)] h-[26px] left-[3px] rounded-[13px] shadow-[0px_1px_4px_0px_#14141f1a] top-[3px] w-[48px]" data-node-id="248:3258" data-name="Active" />
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[27px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3259">
            No
          </p>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[77.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3260">
            Yes
          </p>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[223px] w-[333px]" data-node-id="248:3261" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[243px] whitespace-nowrap" data-node-id="248:3262">
          Stress
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[245px] overflow-clip rounded-[16px] top-[236px] w-[104px]" data-node-id="248:3263" data-name="Yes or no">
          <div className="absolute bg-[var(--pure,white)] h-[26px] left-[53px] rounded-[13px] shadow-[0px_1px_4px_0px_#14141f1a] top-[3px] w-[48px]" data-node-id="248:3264" data-name="Active" />
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[27px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3265">
            No
          </p>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[77.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3266">
            Yes
          </p>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[279px] w-[333px]" data-node-id="248:3267" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[299px] whitespace-nowrap" data-node-id="248:3268">
          Screen before bed
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[32px] left-[245px] overflow-clip rounded-[16px] top-[292px] w-[104px]" data-node-id="248:3269" data-name="Yes or no">
          <div className="absolute bg-[var(--pure,white)] h-[26px] left-[3px] rounded-[13px] shadow-[0px_1px_4px_0px_#14141f1a] top-[3px] w-[48px]" data-node-id="248:3270" data-name="Active" />
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[27px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3271">
            No
          </p>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[77.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[8px] whitespace-nowrap" data-node-id="248:3272">
            Yes
          </p>
        </div>
      </div>
      <a className="absolute content-stretch cursor-pointer flex gap-[6px] items-center left-[22px] top-[600px]" data-node-id="248:3273" data-name="Choose habits">
        <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="248:3274" data-name="Icon/sliders">
          <div className="absolute inset-[20%]" data-node-id="248:3275" data-name="Group">
            <div className="absolute inset-[-6.67%_-6.67%_-6.66%_-6.67%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup4} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] text-left whitespace-nowrap" data-node-id="248:3279">
          Choose habits
        </p>
      </a>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[714px] w-[361px]" data-node-id="248:3280" data-name="Button/Primary">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I248:3280;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I248:3280;131:621">
            Save
          </p>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[44px] left-[16px] top-[774px] w-[361px]" data-node-id="248:3281" data-name="Button/Quiet">
        <div className="absolute h-[44px] left-0 overflow-clip rounded-[22px] top-0 w-[361px]" data-node-id="I248:3281;131:629" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[180.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[13px] w-[361px]" data-node-id="I248:3281;131:630">
            Skip today
          </p>
        </div>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="248:3282" data-name="Home indicator" />
      <a className="absolute bg-[#1515155c] block cursor-pointer h-[852px] left-0 top-0 w-[393px]" data-node-id="248:3292" data-name="Dim" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="248:3215">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="248:3216" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="248:3217" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute backdrop-blur-[15px] bg-[#f2f2f4f0] h-[516px] left-0 overflow-clip rounded-tl-[34px] rounded-tr-[34px] shadow-[0px_-10px_36px_0px_#14141f29] top-[336px] w-[393px]" data-node-id="248:3293" data-name="Day sheet">
        <div className="absolute content-stretch flex flex-col gap-[12px] items-start left-[16px] top-[28px] w-[361px]" data-node-id="248:3302" data-name="Content">
          <div className="content-stretch flex items-start pb-[8px] pl-[6px] pr-[58px] relative shrink-0 w-full" data-node-id="248:3303" data-name="Title">
            <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Semi_Bold'] font-semibold leading-[normal] min-w-px not-italic relative text-[24px] text-[color:var(--carbon,#151515)] tracking-[-0.36px]" data-node-id="248:3304">
              Choose a day
            </p>
          </div>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col items-start overflow-clip relative rounded-[24px] shrink-0 w-full" data-node-id="248:3305" data-name="Days">
            <a className="content-stretch cursor-pointer flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="248:3306" data-name="Day row">
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative text-left" data-node-id="248:3307" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="248:3308">
                  Fri, Dec 11
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="248:3309">
                  Yesterday · Not answered yet
                </p>
              </div>
              <div className="overflow-clip relative shrink-0 size-[20px]" data-node-id="248:3310" data-name="Icon/check">
                <div className="absolute inset-[27.5%_20%]" data-node-id="248:3311" data-name="Group">
                  <div className="absolute inset-[-8.89%_-6.67%]">
                    <img alt="" className="block max-w-none size-full" src={imgGroup5} />
                  </div>
                </div>
              </div>
            </a>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="248:3313" data-name="Hairline" />
            <a className="content-stretch cursor-pointer flex items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="248:3314" data-name="Day row">
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative text-left" data-node-id="248:3315" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="248:3316">
                  Thu, Dec 10
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="248:3317">
                  Answered
                </p>
              </div>
            </a>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="248:3318" data-name="Hairline" />
            <div className="content-stretch flex items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="248:3319" data-name="Day row">
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="248:3320" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="248:3321">
                  Wed, Dec 9
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="248:3322">
                  Answered
                </p>
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="248:3323" data-name="Hairline" />
            <div className="content-stretch flex items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="248:3324" data-name="Day row">
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="248:3325" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="248:3326">
                  Tue, Dec 8
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="248:3327">
                  Not answered yet
                </p>
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="248:3328" data-name="Hairline" />
            <div className="content-stretch flex items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="248:3329" data-name="Day row">
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="248:3330" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="248:3331">
                  Mon, Dec 7
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="248:3332">
                  Answered
                </p>
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="248:3333" data-name="Hairline" />
            <div className="content-stretch flex items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="248:3334" data-name="Day row">
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="248:3335" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="248:3336">
                  Sun, Dec 6
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="248:3337">
                  Answered
                </p>
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="248:3338" data-name="Hairline" />
            <div className="content-stretch flex items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="248:3339" data-name="Day row">
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="248:3340" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="248:3341">
                  Sat, Dec 5
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="248:3342">
                  Answered
                </p>
              </div>
            </div>
          </div>
        </div>
        <a className="absolute block cursor-pointer h-[76px] left-0 top-0 w-[393px]" data-node-id="248:3295" data-name="Sheet header">
          <div className="absolute bg-[#1515152e] h-[5px] left-[178.5px] rounded-[2.5px] top-[8px] w-[36px]" data-node-id="I248:3295;131:911" data-name="Grabber" />
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[24px] text-[color:var(--carbon,#151515)] text-left top-[28px] tracking-[-0.36px] whitespace-nowrap" data-node-id="I248:3295;131:912">{` `}</p>
          <div className="absolute left-[335px] size-[36px] top-[28px]" data-node-id="I248:3295;131:913" data-name="Close">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgClose} />
          </div>
          <div className="absolute left-[343px] overflow-clip size-[20px] top-[36px]" data-node-id="I248:3295;131:914" data-name="Icon/x">
            <div className="absolute inset-1/4" data-node-id="I248:3295;131:915" data-name="Group">
              <div className="absolute inset-[-8%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </a>
      </div>
    </div>
  );
}
