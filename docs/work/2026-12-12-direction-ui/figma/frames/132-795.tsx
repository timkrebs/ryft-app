const assetPathPrefix = "https://www.figma.com/api/mcp/asset/28b42cfc-7d66-41f8-807d-2bcc4d8eb78f";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgMark = `${assetPathPrefix}/99e561ea0cacf3ae.svg`;
const imgMark1 = `${assetPathPrefix}/94221c80cb3c204a.svg`;
const imgGroup1 = `${assetPathPrefix}/0dc6409514044605.svg`;

type ProgressProps = {
  className?: string;
  step?: "3";
};

function Progress({ className, step = "3" }: ProgressProps) {
  return (
    <div className={className || "h-[4px] relative w-[164px]"} data-node-id="131:694">
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-0 rounded-[2px] top-0 w-[24px]" data-node-id="131:695" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[28px] rounded-[2px] top-0 w-[24px]" data-node-id="131:696" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[56px] rounded-[2px] top-0 w-[24px]" data-node-id="131:697" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[84px] rounded-[2px] top-0 w-[24px]" data-node-id="131:698" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[112px] rounded-[2px] top-0 w-[24px]" data-node-id="131:699" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[140px] rounded-[2px] top-0 w-[24px]" data-node-id="131:700" data-name="Tick" />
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

export default function Onboarding4Goal() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="132:795" data-name="Onboarding 4 · Goal">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="132:796" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="132:797">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="132:798" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="132:799" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <Progress className="absolute h-[4px] left-[114.5px] top-[72px] w-[164px]" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="132:818" data-name="Home indicator" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[116px] tracking-[-0.56px] w-[329px]" data-node-id="132:819">
        What are you training for?
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[194px] w-[313px]" data-node-id="132:820">
        RYFT shapes your daily recommendation around it.
      </p>
      <div className="absolute h-[56px] left-[16px] top-[262px] w-[361px]" data-node-id="132:821" data-name="Option Get fitter">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I132:821;131:733" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="I132:821;131:734">
            Get fitter
          </p>
          <div className="absolute left-[318px] size-[24px] top-[15px]" data-node-id="I132:821;131:735" data-name="Mark">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMark} />
          </div>
        </div>
      </div>
      <div className="absolute h-[56px] left-[16px] top-[326px] w-[361px]" data-node-id="132:825" data-name="Option Build strength">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I132:825;131:733" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="I132:825;131:734">
            Build strength
          </p>
          <div className="absolute left-[318px] size-[24px] top-[15px]" data-node-id="I132:825;131:735" data-name="Mark">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMark} />
          </div>
        </div>
      </div>
      <div className="absolute h-[56px] left-[16px] top-[390px] w-[361px]" data-node-id="132:829" data-name="Option Prepare for an event">
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I132:829;131:742" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[16.5px] whitespace-nowrap" data-node-id="I132:829;131:743">
            Prepare for an event
          </p>
          <div className="absolute left-[317.5px] size-[24px] top-[14.5px]" data-node-id="I132:829;131:744" data-name="Mark">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMark1} />
          </div>
          <div className="absolute left-[321.5px] overflow-clip size-[16px] top-[18.5px]" data-node-id="I132:829;131:745" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="I132:829;131:746" data-name="Group">
              <div className="absolute inset-[-12.22%_-9.17%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
      </div>
      <div className="absolute h-[56px] left-[16px] top-[454px] w-[361px]" data-node-id="132:836" data-name="Option Sleep and recover better">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I132:836;131:733" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="I132:836;131:734">
            Sleep and recover better
          </p>
          <div className="absolute left-[318px] size-[24px] top-[15px]" data-node-id="I132:836;131:735" data-name="Mark">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMark} />
          </div>
        </div>
      </div>
      <div className="absolute h-[56px] left-[16px] top-[518px] w-[361px]" data-node-id="132:840" data-name="Option Stay healthy">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I132:840;131:733" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="I132:840;131:734">
            Stay healthy
          </p>
          <div className="absolute left-[318px] size-[24px] top-[15px]" data-node-id="I132:840;131:735" data-name="Mark">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMark} />
          </div>
        </div>
      </div>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[714px] w-[361px]" data-node-id="132:844" data-name="CTA">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I132:844;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I132:844;131:621">
            Continue
          </p>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[44px] left-[16px] top-[774px] w-[361px]" data-node-id="132:847" data-name="Quiet">
        <div className="absolute h-[44px] left-0 overflow-clip rounded-[22px] top-0 w-[361px]" data-node-id="I132:847;131:629" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[180.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[13px] w-[361px]" data-node-id="I132:847;131:630">
            Decide later
          </p>
        </div>
      </a>
    </div>
  );
}