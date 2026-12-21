const assetPathPrefix = "https://www.figma.com/api/mcp/asset/825d2bfc-c72e-4589-9bf4-4c9a09bf8c6c";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgRing = `${assetPathPrefix}/e162857167c70cad.svg`;
const imgRing1 = `${assetPathPrefix}/75c178e46638138f.svg`;
const imgRing2 = `${assetPathPrefix}/be8ee43f50205b32.svg`;
const imgGroup1 = `${assetPathPrefix}/5418c9ac4c2190e5.svg`;
const imgGroup2 = `${assetPathPrefix}/76192abce4cbd045.svg`;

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

export default function Intro5Strain() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="216:2493" data-name="Intro 5 · Strain">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="216:2494" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.8%] whitespace-nowrap" data-node-id="216:2495">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="216:2496" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="216:2497" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="216:2504" data-name="Home indicator" />
      <div className="absolute h-[4px] left-[16px] overflow-clip top-[62px] w-[361px]" data-node-id="216:2534" data-name="Story progress">
        <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-0 rounded-[2px] top-0 w-[67px]" data-node-id="216:2535" data-name="Segment" />
        <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[74px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2536" data-name="Segment" />
        <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[147px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2537" data-name="Segment" />
        <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[221px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2538" data-name="Segment" />
        <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[294px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2539" data-name="Segment" />
      </div>
      <div className="absolute content-stretch flex flex-col gap-[18px] items-start left-[16px] top-[92px] w-[361px]" data-node-id="216:2540" data-name="Content">
        <div className="content-stretch flex gap-[16px] items-center relative shrink-0 w-full" data-node-id="216:2541" data-name="Header">
          <div className="overflow-clip relative shrink-0 size-[88px]" data-node-id="216:2542" data-name="Score ring">
            <div className="absolute left-0 size-[88px] top-0" data-node-id="216:2543" data-name="Ring">
              <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRing} />
            </div>
            <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[19px] not-italic text-[24px] text-[color:var(--carbon,#151515)] top-[30px] tracking-[-1.5%] whitespace-nowrap" data-node-id="216:2546">
              12.4
            </p>
          </div>
          <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="216:2547" data-name="Title">
            <p className="font-['Inter:Semi_Bold'] font-semibold relative shrink-0 text-[32px] text-[color:var(--carbon,#151515)] tracking-[-2%] w-full" data-node-id="216:2548">
              Strain
            </p>
            <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2549">
              0–21
            </p>
          </div>
        </div>
        <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[normal] not-italic relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="216:2550">
          How much load your heart carried today.
        </p>
        <div className="content-stretch flex flex-col gap-[8px] items-start relative shrink-0 w-full" data-node-id="216:2551" data-name="How to read it">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2552">
            How to read it
          </p>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col gap-[12px] items-start p-[16px] relative rounded-[24px] shrink-0 w-full" data-node-id="216:2553" data-name="Card">
            <div className="content-stretch flex gap-[12px] items-center relative shrink-0 w-full" data-node-id="216:2554" data-name="Row">
              <div className="overflow-clip relative shrink-0 size-[32px]" data-node-id="216:2555" data-name="Mini ring">
                <div className="absolute left-0 size-[32px] top-0" data-node-id="216:2556" data-name="Ring">
                  <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRing1} />
                </div>
              </div>
              <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Regular'] font-normal leading-[normal] min-w-px not-italic relative text-[14px] text-[color:var(--carbon,#151515)]" data-node-id="216:2559">
                It builds through the day as your heart works.
              </p>
            </div>
            <div className="content-stretch flex gap-[12px] items-center relative shrink-0 w-full" data-node-id="216:2560" data-name="Row">
              <div className="overflow-clip relative shrink-0 size-[32px]" data-node-id="216:2561" data-name="Mini ring">
                <div className="absolute left-0 size-[32px] top-0" data-node-id="216:2562" data-name="Ring">
                  <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRing2} />
                </div>
              </div>
              <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Regular'] font-normal leading-[normal] min-w-px not-italic relative text-[14px] text-[color:var(--carbon,#151515)]" data-node-id="216:2565">
                Higher means a harder day for your body.
              </p>
            </div>
          </div>
        </div>
        <div className="content-stretch flex flex-col gap-[8px] items-start relative shrink-0 w-full" data-node-id="216:2566" data-name="What goes into it">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2567">
            What goes into it
          </p>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col gap-[14px] items-start p-[16px] relative rounded-[24px] shrink-0 w-full" data-node-id="216:2568" data-name="Card">
            <div className="content-stretch flex gap-[12px] items-start relative shrink-0 w-full" data-node-id="216:2569" data-name="Row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="216:2570" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="216:2571" data-name="Icon/heart">
                  <div className="absolute inset-[22.9%_17.46%_17.5%_17.46%]" data-node-id="216:2572" data-name="Group">
                    <div className="absolute inset-[-6.71%_-6.15%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup1} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start min-w-px relative" data-node-id="216:2574" data-name="Text">
                <div className="content-stretch flex items-center relative shrink-0 w-full" data-node-id="216:2575" data-name="Title row">
                  <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Semi_Bold'] font-semibold leading-[normal] min-w-px not-italic relative text-[15px] text-[color:var(--carbon,#151515)]" data-node-id="216:2576">
                    Heart-rate reserve
                  </p>
                </div>
                <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2577">
                  Counted minute by minute.
                </p>
              </div>
            </div>
            <div className="content-stretch flex gap-[12px] items-start relative shrink-0 w-full" data-node-id="216:2578" data-name="Row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="216:2579" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="216:2580" data-name="Icon/dumbbell">
                  <div className="absolute inset-[30%_15%]" data-node-id="216:2581" data-name="Group">
                    <div className="absolute inset-[-10%_-5.71%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup2} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start min-w-px relative" data-node-id="216:2583" data-name="Text">
                <div className="content-stretch flex items-center relative shrink-0 w-full" data-node-id="216:2584" data-name="Title row">
                  <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Semi_Bold'] font-semibold leading-[normal] min-w-px not-italic relative text-[15px] text-[color:var(--carbon,#151515)]" data-node-id="216:2585">
                    Strength sessions
                  </p>
                </div>
                <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="216:2586">
                  Logged sets add load.
                </p>
              </div>
            </div>
          </div>
        </div>
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[770px]" />
      <a className="absolute bg-[var(--volt,#d1fa38)] block cursor-pointer h-[56px] left-[213px] overflow-clip rounded-[28px] top-[762px] w-[164px]" data-node-id="216:2592" data-name="Button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[82px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[164px]" data-node-id="216:2593">
          Open Today
        </p>
      </a>
    </div>
  );
}
