const assetPathPrefix = "https://www.figma.com/api/mcp/asset/3ac92d29-671c-4f26-8447-6d29280d5c2a";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgRing = `${assetPathPrefix}/931cb3021ad8a34d.svg`;
const imgRing1 = `${assetPathPrefix}/5637e7b6131f7f7c.svg`;
const imgRing2 = `${assetPathPrefix}/93769d5a4a8c2a6b.svg`;
const imgGroup1 = `${assetPathPrefix}/4a4e4fb895611c73.svg`;
const imgGroup2 = `${assetPathPrefix}/352baf132fb2728a.svg`;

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

export default function Intro4Sleep() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="216:2390" data-name="Intro 4 · Sleep">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="216:2391" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.8%] whitespace-nowrap" data-node-id="216:2392">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="216:2393" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="216:2394" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="216:2401" data-name="Home indicator" />
      <div className="absolute h-[4px] left-[16px] overflow-clip top-[62px] w-[361px]" data-node-id="216:2431" data-name="Story progress">
        <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-0 rounded-[2px] top-0 w-[67px]" data-node-id="216:2432" data-name="Segment" />
        <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[74px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2433" data-name="Segment" />
        <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[147px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2434" data-name="Segment" />
        <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[221px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2435" data-name="Segment" />
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[294px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2436" data-name="Segment" />
      </div>
      <div className="absolute content-stretch flex flex-col gap-[18px] items-start left-[16px] top-[92px] w-[361px]" data-node-id="216:2437" data-name="Content">
        <div className="content-stretch flex gap-[16px] items-center relative shrink-0 w-full" data-node-id="216:2438" data-name="Header">
          <div className="overflow-clip relative shrink-0 size-[88px]" data-node-id="216:2439" data-name="Score ring">
            <div className="absolute left-0 size-[88px] top-0" data-node-id="216:2440" data-name="Ring">
              <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRing} />
            </div>
            <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[27px] not-italic text-[30px] text-[color:var(--carbon,#151515)] top-[26px] tracking-[-3%] whitespace-nowrap" data-node-id="216:2443">
              91
            </p>
          </div>
          <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="216:2444" data-name="Title">
            <p className="font-['Inter:Semi_Bold'] font-semibold relative shrink-0 text-[32px] text-[color:var(--carbon,#151515)] tracking-[-2%] w-full" data-node-id="216:2445">
              Sleep
            </p>
            <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2446">
              0–100 %
            </p>
          </div>
        </div>
        <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[normal] not-italic relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="216:2447">
          How much of the sleep you needed you got.
        </p>
        <div className="content-stretch flex flex-col gap-[8px] items-start relative shrink-0 w-full" data-node-id="216:2448" data-name="How to read it">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2449">
            How to read it
          </p>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col gap-[12px] items-start p-[16px] relative rounded-[24px] shrink-0 w-full" data-node-id="216:2450" data-name="Card">
            <div className="content-stretch flex gap-[12px] items-center relative shrink-0 w-full" data-node-id="216:2451" data-name="Row">
              <div className="overflow-clip relative shrink-0 size-[32px]" data-node-id="216:2452" data-name="Mini ring">
                <div className="absolute left-0 size-[32px] top-0" data-node-id="216:2453" data-name="Ring">
                  <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRing1} />
                </div>
              </div>
              <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Regular'] font-normal leading-[normal] min-w-px not-italic relative text-[14px] text-[color:var(--carbon,#151515)]" data-node-id="216:2456">
                High: you got the sleep you needed.
              </p>
            </div>
            <div className="content-stretch flex gap-[12px] items-center relative shrink-0 w-full" data-node-id="216:2457" data-name="Row">
              <div className="overflow-clip relative shrink-0 size-[32px]" data-node-id="216:2458" data-name="Mini ring">
                <div className="absolute left-0 size-[32px] top-0" data-node-id="216:2459" data-name="Ring">
                  <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRing2} />
                </div>
              </div>
              <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Regular'] font-normal leading-[normal] min-w-px not-italic relative text-[14px] text-[color:var(--carbon,#151515)]" data-node-id="216:2462">
                Low: you fell short of your need.
              </p>
            </div>
          </div>
        </div>
        <div className="content-stretch flex flex-col gap-[8px] items-start relative shrink-0 w-full" data-node-id="216:2463" data-name="What goes into it">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2464">
            What goes into it
          </p>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col gap-[14px] items-start p-[16px] relative rounded-[24px] shrink-0 w-full" data-node-id="216:2465" data-name="Card">
            <div className="content-stretch flex gap-[12px] items-start relative shrink-0 w-full" data-node-id="216:2466" data-name="Row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="216:2467" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="216:2468" data-name="Icon/clock">
                  <div className="absolute inset-[15%]" data-node-id="216:2469" data-name="Group">
                    <div className="absolute inset-[-5.71%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup1} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start min-w-px relative" data-node-id="216:2472" data-name="Text">
                <div className="content-stretch flex items-center relative shrink-0 w-full" data-node-id="216:2473" data-name="Title row">
                  <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Semi_Bold'] font-semibold leading-[normal] min-w-px not-italic relative text-[15px] text-[color:var(--carbon,#151515)]" data-node-id="216:2474">
                    Time asleep
                  </p>
                </div>
                <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2475">
                  What you slept, without the time awake.
                </p>
              </div>
            </div>
            <div className="content-stretch flex gap-[12px] items-start relative shrink-0 w-full" data-node-id="216:2476" data-name="Row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="216:2477" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="216:2478" data-name="Icon/target">
                  <div className="absolute inset-[15%]" data-node-id="216:2479" data-name="Group">
                    <div className="absolute inset-[-5.71%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup2} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start min-w-px relative" data-node-id="216:2482" data-name="Text">
                <div className="content-stretch flex items-center relative shrink-0 w-full" data-node-id="216:2483" data-name="Title row">
                  <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Semi_Bold'] font-semibold leading-[normal] min-w-px not-italic relative text-[15px] text-[color:var(--carbon,#151515)]" data-node-id="216:2484">
                    Your sleep need
                  </p>
                </div>
                <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2485">
                  Learned from your own nights.
                </p>
              </div>
            </div>
          </div>
        </div>
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[770px]" />
      <a className="absolute bg-[var(--volt,#d1fa38)] block cursor-pointer h-[56px] left-[253px] overflow-clip rounded-[28px] top-[762px] w-[124px]" data-node-id="216:2491" data-name="Button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[62px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[124px]" data-node-id="216:2492">
          Next
        </p>
      </a>
    </div>
  );
}
