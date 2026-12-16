const assetPathPrefix = "https://www.figma.com/api/mcp/asset/7555660b-083f-4a6e-b2d3-88b7786a474e";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/32206419a0425c3e.svg`;

type ProgressProps = {
  className?: string;
  step?: "4";
};

function Progress({ className, step = "4" }: ProgressProps) {
  return (
    <div className={className || "h-[4px] relative w-[164px]"} data-node-id="131:701">
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-0 rounded-[2px] top-0 w-[24px]" data-node-id="131:702" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[28px] rounded-[2px] top-0 w-[24px]" data-node-id="131:703" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[56px] rounded-[2px] top-0 w-[24px]" data-node-id="131:704" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[84px] rounded-[2px] top-0 w-[24px]" data-node-id="131:705" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[112px] rounded-[2px] top-0 w-[24px]" data-node-id="131:706" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[140px] rounded-[2px] top-0 w-[24px]" data-node-id="131:707" data-name="Tick" />
    </div>
  );
}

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

export default function Onboarding6WhatDoYouWear() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="132:898" data-name="Onboarding 6 · What do you wear">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="132:899" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="132:900">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="132:901" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="132:902" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <Progress className="absolute h-[4px] left-[114.5px] top-[72px] w-[164px]" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="132:921" data-name="Home indicator" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[116px] tracking-[-0.56px] w-[329px]" data-node-id="132:922">
        What do you wear?
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[160px] w-[313px]" data-node-id="132:923">
        Choose the one you wear most. You can add more later.
      </p>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[224px] w-[361px]" data-node-id="132:924" data-name="Option Apple Watch">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I132:924;208:2016" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-left top-[17px] whitespace-nowrap" data-node-id="I132:924;208:2017">
            Apple Watch
          </p>
          <div className="absolute left-[322px] overflow-clip size-[20px] top-[17px]" data-node-id="I132:924;208:2019" data-name="Icon/right">
            <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="I132:924;208:2020" data-name="Group">
              <div className="absolute inset-[-6.67%_-13.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[68px] left-[16px] top-[288px] w-[361px]" data-node-id="132:931" data-name="Option Garmin">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[68px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I132:931;208:2023" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-left top-[13px] whitespace-nowrap" data-node-id="I132:931;208:2024">
            Garmin
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[17px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-left top-[37px] whitespace-nowrap" data-node-id="I132:931;208:2025">
            Direct connection available
          </p>
          <div className="absolute left-[322px] overflow-clip size-[20px] top-[23px]" data-node-id="I132:931;208:2027" data-name="Icon/right">
            <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="I132:931;208:2028" data-name="Group">
              <div className="absolute inset-[-6.67%_-13.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[68px] left-[16px] top-[364px] w-[361px]" data-node-id="132:939" data-name="Option Suunto">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[68px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I132:939;208:2023" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-left top-[13px] whitespace-nowrap" data-node-id="I132:939;208:2024">
            Suunto
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[17px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-left top-[37px] whitespace-nowrap" data-node-id="I132:939;208:2025">
            Direct connection available
          </p>
          <div className="absolute left-[322px] overflow-clip size-[20px] top-[23px]" data-node-id="I132:939;208:2027" data-name="Icon/right">
            <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="I132:939;208:2028" data-name="Group">
              <div className="absolute inset-[-6.67%_-13.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[440px] w-[361px]" data-node-id="132:944" data-name="Option Oura">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I132:944;208:2016" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-left top-[17px] whitespace-nowrap" data-node-id="I132:944;208:2017">
            Oura
          </p>
          <div className="absolute left-[322px] overflow-clip size-[20px] top-[17px]" data-node-id="I132:944;208:2019" data-name="Icon/right">
            <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="I132:944;208:2020" data-name="Group">
              <div className="absolute inset-[-6.67%_-13.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[504px] w-[361px]" data-node-id="132:948" data-name="Option Polar">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I132:948;208:2016" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-left top-[17px] whitespace-nowrap" data-node-id="I132:948;208:2017">
            Polar
          </p>
          <div className="absolute left-[322px] overflow-clip size-[20px] top-[17px]" data-node-id="I132:948;208:2019" data-name="Icon/right">
            <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="I132:948;208:2020" data-name="Group">
              <div className="absolute inset-[-6.67%_-13.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[568px] w-[361px]" data-node-id="132:952" data-name="Option Other via Apple Health">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I132:952;208:2016" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-left top-[17px] whitespace-nowrap" data-node-id="I132:952;208:2017">
            Other via Apple Health
          </p>
          <div className="absolute left-[322px] overflow-clip size-[20px] top-[17px]" data-node-id="I132:952;208:2019" data-name="Icon/right">
            <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="I132:952;208:2020" data-name="Group">
              <div className="absolute inset-[-6.67%_-13.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[632px] w-[361px]" data-node-id="208:2062" data-name="Option No device">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I208:2062;208:2016" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-left top-[17px] whitespace-nowrap" data-node-id="I208:2062;208:2017">{`I don't have a device`}</p>
          <div className="absolute left-[322px] overflow-clip size-[20px] top-[17px]" data-node-id="I208:2062;208:2019" data-name="Icon/right">
            <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="I208:2062;208:2020" data-name="Group">
              <div className="absolute inset-[-6.67%_-13.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
      </a>
    </div>
  );
}
