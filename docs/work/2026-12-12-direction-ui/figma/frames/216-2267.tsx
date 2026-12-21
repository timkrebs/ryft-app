const assetPathPrefix = "https://www.figma.com/api/mcp/asset/332ad0ab-05a9-4d83-8c2a-5d745a75d240";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgRing = `${assetPathPrefix}/0329288183ab8f3a.svg`;
const imgRing1 = `${assetPathPrefix}/842cf3020e99931a.svg`;
const imgRing2 = `${assetPathPrefix}/f92ba3abefe09c78.svg`;
const imgGroup1 = `${assetPathPrefix}/429d61eaa04d2ed8.svg`;
const imgGroup2 = `${assetPathPrefix}/5418c9ac4c2190e5.svg`;
const imgGroup3 = `${assetPathPrefix}/56195d22401fbaad.svg`;
const imgGroup4 = `${assetPathPrefix}/91f4cc03d0af102a.svg`;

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

export default function Intro3Recovery() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="216:2267" data-name="Intro 3 · Recovery">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="216:2268" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.8%] whitespace-nowrap" data-node-id="216:2269">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="216:2270" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="216:2271" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="216:2278" data-name="Home indicator" />
      <div className="absolute h-[4px] left-[16px] overflow-clip top-[62px] w-[361px]" data-node-id="216:2308" data-name="Story progress">
        <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-0 rounded-[2px] top-0 w-[67px]" data-node-id="216:2309" data-name="Segment" />
        <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[74px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2310" data-name="Segment" />
        <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[147px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2311" data-name="Segment" />
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[221px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2312" data-name="Segment" />
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[294px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2313" data-name="Segment" />
      </div>
      <div className="absolute content-stretch flex flex-col gap-[18px] items-start left-[16px] top-[92px] w-[361px]" data-node-id="216:2314" data-name="Content">
        <div className="content-stretch flex gap-[16px] items-center relative shrink-0 w-full" data-node-id="216:2315" data-name="Header">
          <div className="overflow-clip relative shrink-0 size-[88px]" data-node-id="216:2316" data-name="Score ring">
            <div className="absolute left-0 size-[88px] top-0" data-node-id="216:2317" data-name="Ring">
              <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRing} />
            </div>
            <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[25px] not-italic text-[30px] text-[color:var(--carbon,#151515)] top-[26px] tracking-[-3%] whitespace-nowrap" data-node-id="216:2320">
              82
            </p>
          </div>
          <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="216:2321" data-name="Title">
            <p className="font-['Inter:Semi_Bold'] font-semibold relative shrink-0 text-[32px] text-[color:var(--carbon,#151515)] tracking-[-2%] w-full" data-node-id="216:2322">
              Recovery
            </p>
            <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2323">
              1–100
            </p>
          </div>
        </div>
        <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[normal] not-italic relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="216:2324">
          How your body handled last night, against your own baseline.
        </p>
        <div className="content-stretch flex flex-col gap-[8px] items-start relative shrink-0 w-full" data-node-id="216:2325" data-name="How to read it">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2326">
            How to read it
          </p>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col gap-[12px] items-start p-[16px] relative rounded-[24px] shrink-0 w-full" data-node-id="216:2327" data-name="Card">
            <div className="content-stretch flex gap-[12px] items-center relative shrink-0 w-full" data-node-id="216:2328" data-name="Row">
              <div className="overflow-clip relative shrink-0 size-[32px]" data-node-id="216:2329" data-name="Mini ring">
                <div className="absolute left-0 size-[32px] top-0" data-node-id="216:2330" data-name="Ring">
                  <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRing1} />
                </div>
              </div>
              <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Regular'] font-normal leading-[normal] min-w-px not-italic relative text-[14px] text-[color:var(--carbon,#151515)]" data-node-id="216:2333">
                High: your body is ready for load.
              </p>
            </div>
            <div className="content-stretch flex gap-[12px] items-center relative shrink-0 w-full" data-node-id="216:2334" data-name="Row">
              <div className="overflow-clip relative shrink-0 size-[32px]" data-node-id="216:2335" data-name="Mini ring">
                <div className="absolute left-0 size-[32px] top-0" data-node-id="216:2336" data-name="Ring">
                  <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRing2} />
                </div>
              </div>
              <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Regular'] font-normal leading-[normal] min-w-px not-italic relative text-[14px] text-[color:var(--carbon,#151515)]" data-node-id="216:2339">
                Low: it is still catching up.
              </p>
            </div>
          </div>
        </div>
        <div className="content-stretch flex flex-col gap-[8px] items-start relative shrink-0 w-full" data-node-id="216:2340" data-name="What goes into it">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2341">
            What goes into it
          </p>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col gap-[14px] items-start p-[16px] relative rounded-[24px] shrink-0 w-full" data-node-id="216:2342" data-name="Card">
            <div className="content-stretch flex gap-[12px] items-start relative shrink-0 w-full" data-node-id="216:2343" data-name="Row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="216:2344" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="216:2345" data-name="Icon/pulse">
                  <div className="absolute inset-[30%_10%]" data-node-id="216:2346" data-name="Group">
                    <div className="absolute inset-[-10%_-5%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup1} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="216:2348" data-name="Text">
                <div className="content-stretch flex font-['Inter:Semi_Bold'] font-semibold gap-[8px] items-center relative shrink-0 text-[color:var(--carbon,#151515)] w-full" data-node-id="216:2349" data-name="Title row">
                  <p className="flex-[1_0_0] min-w-px relative text-[15px]" data-node-id="216:2350">
                    Heart rate variability
                  </p>
                  <p className="relative shrink-0 text-[13px] whitespace-nowrap" data-node-id="216:2351">
                    45 %
                  </p>
                </div>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2352">
                  Overnight, against your last 30 days.
                </p>
              </div>
            </div>
            <div className="content-stretch flex gap-[12px] items-start relative shrink-0 w-full" data-node-id="216:2353" data-name="Row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="216:2354" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="216:2355" data-name="Icon/heart">
                  <div className="absolute inset-[22.9%_17.46%_17.5%_17.46%]" data-node-id="216:2356" data-name="Group">
                    <div className="absolute inset-[-6.71%_-6.15%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup2} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="216:2358" data-name="Text">
                <div className="content-stretch flex font-['Inter:Semi_Bold'] font-semibold gap-[8px] items-center relative shrink-0 text-[color:var(--carbon,#151515)] w-full" data-node-id="216:2359" data-name="Title row">
                  <p className="flex-[1_0_0] min-w-px relative text-[15px]" data-node-id="216:2360">
                    Resting heart rate
                  </p>
                  <p className="relative shrink-0 text-[13px] whitespace-nowrap" data-node-id="216:2361">
                    25 %
                  </p>
                </div>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2362">
                  Lower than usual raises the score.
                </p>
              </div>
            </div>
            <div className="content-stretch flex gap-[12px] items-start relative shrink-0 w-full" data-node-id="216:2363" data-name="Row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="216:2364" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="216:2365" data-name="Icon/moon">
                  <div className="absolute inset-[20%_20%_15.46%_15.46%]" data-node-id="216:2366" data-name="Group">
                    <div className="absolute inset-[-6.2%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup3} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="216:2368" data-name="Text">
                <div className="content-stretch flex font-['Inter:Semi_Bold'] font-semibold gap-[8px] items-center relative shrink-0 text-[color:var(--carbon,#151515)] w-full" data-node-id="216:2369" data-name="Title row">
                  <p className="flex-[1_0_0] min-w-px relative text-[15px]" data-node-id="216:2370">
                    Sleep performance
                  </p>
                  <p className="relative shrink-0 text-[13px] whitespace-nowrap" data-node-id="216:2371">
                    25 %
                  </p>
                </div>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2372">
                  How much of your sleep need you got.
                </p>
              </div>
            </div>
            <div className="content-stretch flex gap-[12px] items-start relative shrink-0 w-full" data-node-id="216:2373" data-name="Row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="216:2374" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="216:2375" data-name="Icon/wind">
                  <div className="absolute inset-[15%_12.5%_15%_15%]" data-node-id="216:2376" data-name="Group">
                    <div className="absolute inset-[-5.71%_-5.52%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup4} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="216:2378" data-name="Text">
                <div className="content-stretch flex font-['Inter:Semi_Bold'] font-semibold gap-[8px] items-center relative shrink-0 text-[color:var(--carbon,#151515)] w-full" data-node-id="216:2379" data-name="Title row">
                  <p className="flex-[1_0_0] min-w-px relative text-[15px]" data-node-id="216:2380">
                    Respiratory rate
                  </p>
                  <p className="relative shrink-0 text-[13px] whitespace-nowrap" data-node-id="216:2381">
                    5 %
                  </p>
                </div>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2382">
                  Higher than usual lowers the score.
                </p>
              </div>
            </div>
          </div>
        </div>
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[770px]" />
      <a className="absolute bg-[var(--volt,#d1fa38)] block cursor-pointer h-[56px] left-[253px] overflow-clip rounded-[28px] top-[762px] w-[124px]" data-node-id="216:2388" data-name="Button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[62px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[124px]" data-node-id="216:2389">
          Next
        </p>
      </a>
    </div>
  );
}
