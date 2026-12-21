const assetPathPrefix = "https://www.figma.com/api/mcp/asset/3d4694f7-56ae-4529-880f-61c98a2ab81c";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgRing = `${assetPathPrefix}/e4c5f8c399cfeb9a.svg`;
const imgRing1 = `${assetPathPrefix}/06d0f6798d7b2e3a.svg`;
const imgRing2 = `${assetPathPrefix}/d8b5ebb4f6210fd6.svg`;
const imgGroup1 = `${assetPathPrefix}/429d61eaa04d2ed8.svg`;
const imgGroup2 = `${assetPathPrefix}/56195d22401fbaad.svg`;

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

export default function Intro2Readiness() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="216:2164" data-name="Intro 2 · Readiness">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="216:2165" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.8%] whitespace-nowrap" data-node-id="216:2166">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="216:2167" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="216:2168" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="216:2175" data-name="Home indicator" />
      <div className="absolute h-[4px] left-[16px] overflow-clip top-[62px] w-[361px]" data-node-id="216:2205" data-name="Story progress">
        <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-0 rounded-[2px] top-0 w-[67px]" data-node-id="216:2206" data-name="Segment" />
        <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[74px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2207" data-name="Segment" />
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[147px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2208" data-name="Segment" />
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[221px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2209" data-name="Segment" />
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[294px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2210" data-name="Segment" />
      </div>
      <div className="absolute content-stretch flex flex-col gap-[18px] items-start left-[16px] top-[92px] w-[361px]" data-node-id="216:2211" data-name="Content">
        <div className="content-stretch flex gap-[16px] items-center relative shrink-0 w-full" data-node-id="216:2212" data-name="Header">
          <div className="overflow-clip relative shrink-0 size-[88px]" data-node-id="216:2213" data-name="Score ring">
            <div className="absolute left-0 size-[88px] top-0" data-node-id="216:2214" data-name="Ring">
              <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRing} />
            </div>
            <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[26px] not-italic text-[30px] text-[color:var(--carbon,#151515)] top-[26px] tracking-[-3%] whitespace-nowrap" data-node-id="216:2217">
              78
            </p>
          </div>
          <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="216:2218" data-name="Title">
            <p className="font-['Inter:Semi_Bold'] font-semibold relative shrink-0 text-[32px] text-[color:var(--carbon,#151515)] tracking-[-2%] w-full" data-node-id="216:2219">
              Readiness
            </p>
            <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2220">
              1–100
            </p>
          </div>
        </div>
        <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[normal] not-italic relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="216:2221">
          How ready you are for today’s strain. It brings your recovery and your sleep together.
        </p>
        <div className="content-stretch flex flex-col gap-[8px] items-start relative shrink-0 w-full" data-node-id="216:2222" data-name="How to read it">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2223">
            How to read it
          </p>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col gap-[12px] items-start p-[16px] relative rounded-[24px] shrink-0 w-full" data-node-id="216:2224" data-name="Card">
            <div className="content-stretch flex gap-[12px] items-center relative shrink-0 w-full" data-node-id="216:2225" data-name="Row">
              <div className="overflow-clip relative shrink-0 size-[32px]" data-node-id="216:2226" data-name="Mini ring">
                <div className="absolute left-0 size-[32px] top-0" data-node-id="216:2227" data-name="Ring">
                  <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRing1} />
                </div>
              </div>
              <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Regular'] font-normal leading-[normal] min-w-px not-italic relative text-[14px] text-[color:var(--carbon,#151515)]" data-node-id="216:2230">
                High: a good day to take on more.
              </p>
            </div>
            <div className="content-stretch flex gap-[12px] items-center relative shrink-0 w-full" data-node-id="216:2231" data-name="Row">
              <div className="overflow-clip relative shrink-0 size-[32px]" data-node-id="216:2232" data-name="Mini ring">
                <div className="absolute left-0 size-[32px] top-0" data-node-id="216:2233" data-name="Ring">
                  <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRing2} />
                </div>
              </div>
              <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Regular'] font-normal leading-[normal] min-w-px not-italic relative text-[14px] text-[color:var(--carbon,#151515)]" data-node-id="216:2236">
                Low: keep it light and let your body catch up.
              </p>
            </div>
          </div>
        </div>
        <div className="content-stretch flex flex-col gap-[8px] items-start relative shrink-0 w-full" data-node-id="216:2237" data-name="What goes into it">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2238">
            What goes into it
          </p>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col gap-[14px] items-start p-[16px] relative rounded-[24px] shrink-0 w-full" data-node-id="216:2239" data-name="Card">
            <div className="content-stretch flex gap-[12px] items-start relative shrink-0 w-full" data-node-id="216:2240" data-name="Row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="216:2241" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="216:2242" data-name="Icon/pulse">
                  <div className="absolute inset-[30%_10%]" data-node-id="216:2243" data-name="Group">
                    <div className="absolute inset-[-10%_-5%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup1} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="216:2245" data-name="Text">
                <div className="content-stretch flex font-['Inter:Semi_Bold'] font-semibold gap-[8px] items-center relative shrink-0 text-[color:var(--carbon,#151515)] w-full" data-node-id="216:2246" data-name="Title row">
                  <p className="flex-[1_0_0] min-w-px relative text-[15px]" data-node-id="216:2247">
                    Recovery
                  </p>
                  <p className="relative shrink-0 text-[13px] whitespace-nowrap" data-node-id="216:2248">
                    60 %
                  </p>
                </div>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2249">
                  How your body handled last night.
                </p>
              </div>
            </div>
            <div className="content-stretch flex gap-[12px] items-start relative shrink-0 w-full" data-node-id="216:2250" data-name="Row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="216:2251" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="216:2252" data-name="Icon/moon">
                  <div className="absolute inset-[20%_20%_15.46%_15.46%]" data-node-id="216:2253" data-name="Group">
                    <div className="absolute inset-[-6.2%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup2} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="216:2255" data-name="Text">
                <div className="content-stretch flex font-['Inter:Semi_Bold'] font-semibold gap-[8px] items-center relative shrink-0 text-[color:var(--carbon,#151515)] w-full" data-node-id="216:2256" data-name="Title row">
                  <p className="flex-[1_0_0] min-w-px relative text-[15px]" data-node-id="216:2257">
                    Sleep performance
                  </p>
                  <p className="relative shrink-0 text-[13px] whitespace-nowrap" data-node-id="216:2258">
                    40 %
                  </p>
                </div>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2259">
                  How much of your sleep need you got.
                </p>
              </div>
            </div>
          </div>
        </div>
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[770px]" />
      <a className="absolute bg-[var(--volt,#d1fa38)] block cursor-pointer h-[56px] left-[253px] overflow-clip rounded-[28px] top-[762px] w-[124px]" data-node-id="216:2265" data-name="Button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[62px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[124px]" data-node-id="216:2266">
          Next
        </p>
      </a>
    </div>
  );
}
