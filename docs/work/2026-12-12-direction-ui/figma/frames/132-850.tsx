const assetPathPrefix = "https://www.figma.com/api/mcp/asset/27184906-acac-4136-92b9-11aa1729e52e";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;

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

export default function Onboarding5AboutYou() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="132:850" data-name="Onboarding 5 · About you">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="132:851" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="132:852">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="132:853" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="132:854" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <Progress className="absolute h-[4px] left-[114.5px] top-[72px] w-[164px]" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="132:873" data-name="Home indicator" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[116px] tracking-[-0.56px] w-[329px]" data-node-id="132:874">
        About you
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[160px] w-[313px]" data-node-id="132:875">
        Used for your heart-rate zones and RYFT Age.
      </p>
      <div className="absolute h-[60px] left-[16px] top-[228px] w-[361px]" data-node-id="132:876" data-name="Birth year">
        <div className="[word-break:break-word] absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[60px] leading-[normal] left-0 not-italic overflow-clip rounded-[18px] top-0 w-[361px] whitespace-nowrap" data-node-id="I132:876;131:783" data-name="Field">
          <p className="absolute font-['Inter:Medium'] font-medium left-[17px] text-[11px] text-[color:var(--muted,#6c6c73)] top-[9px]" data-node-id="I132:876;131:784">
            Birth year
          </p>
          <p className="absolute font-['Inter:Semi_Bold'] font-semibold left-[17px] text-[16px] text-[color:var(--carbon,#151515)] top-[27px]" data-node-id="I132:876;131:785">
            1994
          </p>
        </div>
      </div>
      <div className="absolute h-[60px] left-[16px] top-[298px] w-[361px]" data-node-id="132:880" data-name="Sex">
        <div className="[word-break:break-word] absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[60px] leading-[normal] left-0 not-italic overflow-clip rounded-[18px] top-0 w-[361px] whitespace-nowrap" data-node-id="I132:880;131:783" data-name="Field">
          <p className="absolute font-['Inter:Medium'] font-medium left-[17px] text-[11px] text-[color:var(--muted,#6c6c73)] top-[9px]" data-node-id="I132:880;131:784">
            Sex
          </p>
          <p className="absolute font-['Inter:Semi_Bold'] font-semibold left-[17px] text-[16px] text-[color:var(--carbon,#151515)] top-[27px]" data-node-id="I132:880;131:785">
            Male
          </p>
        </div>
      </div>
      <div className="absolute h-[60px] left-[16px] top-[368px] w-[361px]" data-node-id="132:884" data-name="Weight">
        <div className="[word-break:break-word] absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[60px] leading-[normal] left-0 not-italic overflow-clip rounded-[18px] top-0 w-[361px] whitespace-nowrap" data-node-id="I132:884;131:783" data-name="Field">
          <p className="absolute font-['Inter:Medium'] font-medium left-[17px] text-[11px] text-[color:var(--muted,#6c6c73)] top-[9px]" data-node-id="I132:884;131:784">
            Weight
          </p>
          <p className="absolute font-['Inter:Semi_Bold'] font-semibold left-[17px] text-[16px] text-[color:var(--carbon,#151515)] top-[27px]" data-node-id="I132:884;131:785">
            78 kg
          </p>
        </div>
      </div>
      <div className="absolute h-[60px] left-[16px] top-[438px] w-[361px]" data-node-id="132:888" data-name="Units">
        <div className="[word-break:break-word] absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[60px] leading-[normal] left-0 not-italic overflow-clip rounded-[18px] top-0 w-[361px] whitespace-nowrap" data-node-id="I132:888;131:783" data-name="Field">
          <p className="absolute font-['Inter:Medium'] font-medium left-[17px] text-[11px] text-[color:var(--muted,#6c6c73)] top-[9px]" data-node-id="I132:888;131:784">
            Units
          </p>
          <p className="absolute font-['Inter:Semi_Bold'] font-semibold left-[17px] text-[16px] text-[color:var(--carbon,#151515)] top-[27px]" data-node-id="I132:888;131:785">
            Metric · from your iPhone
          </p>
        </div>
      </div>
      <div className="[word-break:break-word] absolute bg-[var(--pure,white)] h-[66px] leading-[normal] left-[16px] not-italic overflow-clip rounded-[24px] top-[514px] w-[361px] whitespace-nowrap" data-node-id="132:892" data-name="Estimates">
        <p className="absolute font-['Inter:Medium'] font-medium left-[18px] text-[11px] text-[color:var(--muted,#6c6c73)] top-[12px]" data-node-id="132:893">
          From this RYFT estimates
        </p>
        <p className="absolute font-['Inter:Semi_Bold'] font-semibold left-[18px] text-[14px] text-[color:var(--carbon,#151515)] top-[32px]" data-node-id="132:894">
          Max heart rate 188 bpm · Sleep need 7h 45m
        </p>
      </div>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[762px] w-[361px]" data-node-id="132:895" data-name="CTA">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I132:895;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I132:895;131:621">
            Continue
          </p>
        </div>
      </a>
    </div>
  );
}
