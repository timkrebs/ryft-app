const assetPathPrefix = "https://www.figma.com/api/mcp/asset/02d00cbf-b530-4111-ac05-8f2053d20cc5";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/25ad3d0f502a7c77.svg`;
const imgGroup2 = `${assetPathPrefix}/b4f39bdddf488ccf.svg`;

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

export default function JournalOfflineDayNotLoaded() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="248:3509" data-name="Journal · Offline · Day not loaded">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="248:3510" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="248:3511">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="248:3512" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="248:3513" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="248:3520">
        Journal
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[22px] not-italic text-[28px] text-[color:var(--carbon,#151515)] top-[106px] tracking-[-0.56px] whitespace-nowrap" data-node-id="248:3521">
        How was yesterday?
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[22px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[146px] w-[345px]" data-node-id="248:3522">
        Your answers show what changes your mornings.
      </p>
      <a className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid content-stretch cursor-pointer flex gap-[6px] h-[36px] items-center left-[14px] overflow-clip px-[14px] rounded-[18px] top-[202px]" data-node-id="248:3523" data-name="Day">
        <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="248:3524" data-name="Icon/calendar">
          <div className="absolute inset-[15%_17.5%_17.5%_17.5%]" data-node-id="248:3525" data-name="Group">
            <div className="absolute inset-[-5.93%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] text-left whitespace-nowrap" data-node-id="248:3528">
          Fri, Dec 11
        </p>
        <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="248:3529" data-name="Icon/down">
          <div className="absolute bottom-[35%] left-1/4 right-1/4 top-[40%]" data-node-id="248:3530" data-name="Group">
            <div className="absolute inset-[-16%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] opacity-40 top-[714px] w-[361px]" data-node-id="248:3576" data-name="Button/Primary">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I248:3576;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I248:3576;131:621">
            Save
          </p>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[44px] left-[16px] top-[774px] w-[361px]" data-node-id="248:3577" data-name="Button/Quiet">
        <div className="absolute h-[44px] left-0 overflow-clip rounded-[22px] top-0 w-[361px]" data-node-id="I248:3577;131:629" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[180.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[13px] w-[361px]" data-node-id="I248:3577;131:630">
            Skip today
          </p>
        </div>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="248:3578" data-name="Home indicator" />
      <div className="absolute content-stretch flex flex-col gap-[4px] items-start left-[22px] top-[250px] w-[349px]" data-node-id="248:3588" data-name="Notice">
        <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[normal] not-italic relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="248:3589">
          This journal day isn’t on this iPhone yet.
        </p>
        <a className="content-stretch cursor-pointer flex h-[44px] items-center justify-center overflow-clip relative rounded-[22px] shrink-0 w-full" data-node-id="248:3590" data-name="Button/Quiet">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[15px] text-[color:var(--muted,#6c6c73)] text-left whitespace-nowrap" data-node-id="248:3591">
            Try again
          </p>
        </a>
      </div>
    </div>
  );
}
