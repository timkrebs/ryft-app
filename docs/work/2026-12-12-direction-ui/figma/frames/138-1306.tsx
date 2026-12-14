const assetPathPrefix = "https://www.figma.com/api/mcp/asset/779b6c3c-ebde-4847-b1f8-826aec0639c0";
const imgStateOn = `${assetPathPrefix}/3e1218127ebf8f0b.svg`;
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;

type ToggleProps = {
  className?: string;
  state?: "On";
};

function Toggle({ className, state = "On" }: ToggleProps) {
  return (
    <div className={className || "h-[31px] relative w-[51px]"} data-node-id="131:724">
      <div className="absolute inset-[0_-1.96%_-6.45%_0]">
        <img alt="" className="block max-w-none size-full" src={imgStateOn} />
      </div>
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

export default function ProfileUnitsAndDisplay() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="138:1306" data-name="Profile · Units and display">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="138:1307" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="138:1308">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="138:1309" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="138:1310" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[196.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="138:1322">
        Units and display
      </p>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="138:1323" data-name="Home indicator" />
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[104px] whitespace-nowrap" data-node-id="138:1324">
        Follows your iPhone
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[104px] left-[14px] overflow-clip rounded-[24px] top-[128px] w-[365px]" data-node-id="138:1325" data-name="Follows your iPhone">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="138:1326">
          Units
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[349px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-right top-[18px] whitespace-nowrap" data-node-id="138:1327">
          Metric
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[51px] w-[333px]" data-node-id="138:1328" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="138:1329">
          Language
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[349px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-right top-[70px] whitespace-nowrap" data-node-id="138:1330">
          English
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[252px] whitespace-nowrap" data-node-id="138:1331">
        Display
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[60px] left-[14px] overflow-clip rounded-[24px] top-[276px] w-[365px]" data-node-id="138:1332" data-name="Display">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="138:1333">
          Large numbers
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="138:1334">
          On Today, Sleep and Train
        </p>
        <Toggle className="absolute h-[31px] left-[300px] top-[14.5px] w-[51px]" />
      </div>
    </div>
  );
}