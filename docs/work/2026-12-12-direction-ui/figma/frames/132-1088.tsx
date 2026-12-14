const assetPathPrefix = "https://www.figma.com/api/mcp/asset/f5736bee-f439-47b0-b46a-a26c778627b3";
const imgStateOff = `${assetPathPrefix}/2213345b8902d137.svg`;
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/feb47d9a50ca5369.svg`;
const imgDot = `${assetPathPrefix}/9059b82231820bec.svg`;
const imgDot1 = `${assetPathPrefix}/67c5f62004e96a21.svg`;
const imgDot2 = `${assetPathPrefix}/5e09896688afa191.svg`;
const imgDot3 = `${assetPathPrefix}/72dd97442da1076a.svg`;
const imgDot4 = `${assetPathPrefix}/a4c5826c618f7c7c.svg`;

type ToggleProps = {
  className?: string;
  state?: "Off";
};

function Toggle({ className, state = "Off" }: ToggleProps) {
  return (
    <div className={className || "h-[31px] relative w-[51px]"} data-node-id="131:727">
      <div className="absolute inset-[0_0_-6.45%_-1.96%]">
        <img alt="" className="block max-w-none size-full" src={imgStateOff} />
      </div>
    </div>
  );
}

type ProgressProps = {
  className?: string;
  step?: "5";
};

function Progress({ className, step = "5" }: ProgressProps) {
  return (
    <div className={className || "h-[4px] relative w-[164px]"} data-node-id="131:708">
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-0 rounded-[2px] top-0 w-[24px]" data-node-id="131:709" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[28px] rounded-[2px] top-0 w-[24px]" data-node-id="131:710" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[56px] rounded-[2px] top-0 w-[24px]" data-node-id="131:711" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[84px] rounded-[2px] top-0 w-[24px]" data-node-id="131:712" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[112px] rounded-[2px] top-0 w-[24px]" data-node-id="131:713" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[140px] rounded-[2px] top-0 w-[24px]" data-node-id="131:714" data-name="Tick" />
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

export default function Onboarding8AppleHealth() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="132:1088" data-name="Onboarding 8 · Apple Health">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="132:1089" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="132:1090">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="132:1091" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="132:1092" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <Progress className="absolute h-[4px] left-[114.5px] top-[72px] w-[164px]" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="132:1111" data-name="Home indicator" />
      <div className="absolute bg-[var(--pure,white)] left-[168.5px] overflow-clip rounded-[18px] size-[56px] top-[104px]" data-node-id="132:1112" data-name="Icon tile">
        <div className="absolute left-[14px] overflow-clip size-[28px] top-[14px]" data-node-id="132:1113" data-name="Icon/heart">
          <div className="absolute inset-[22.9%_17.46%_17.5%_17.46%]" data-node-id="132:1114" data-name="Group">
            <div className="absolute inset-[-6.29%_-5.76%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[176px] tracking-[-0.56px] w-[329px]" data-node-id="132:1116">
        Allow access to Apple Health
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[254px] w-[313px]" data-node-id="132:1117">
        RYFT reads your data to build your scores. On the next screen, choose Turn On All.
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[340px] left-[46px] overflow-clip rounded-[28px] shadow-[0px_10px_28px_0px_#14141f1a] top-[350px] w-[301px]" data-node-id="132:1118" data-name="System sheet (drawing)">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[150.5px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[18px] whitespace-nowrap" data-node-id="132:1119">
          Health Access
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] border-[2.5px] border-[var(--volt,#d1fa38)] border-solid h-[44px] left-[12px] overflow-clip rounded-[14px] top-[52px] w-[277px]" data-node-id="132:1120" data-name="Turn On All">
          <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[13.5px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[10.5px] whitespace-nowrap" data-node-id="132:1121">
            Turn On All
          </p>
        </div>
        <div className="absolute left-[18px] size-[10px] top-[126px]" data-node-id="132:1122" data-name="Dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot} />
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[8px] left-[40px] rounded-[4px] top-[127px] w-[110px]" data-node-id="132:1123" data-name="Line" />
        <Toggle className="absolute h-[31px] left-[238px] top-[116px] w-[51px]" />
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[40px] top-[153px] w-[249px]" data-node-id="132:1127" data-name="Hairline" />
        <div className="absolute left-[18px] size-[10px] top-[170px]" data-node-id="132:1128" data-name="Dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot1} />
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[8px] left-[40px] rounded-[4px] top-[171px] w-[140px]" data-node-id="132:1129" data-name="Line" />
        <Toggle className="absolute h-[31px] left-[238px] top-[160px] w-[51px]" />
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[40px] top-[197px] w-[249px]" data-node-id="132:1133" data-name="Hairline" />
        <div className="absolute left-[18px] size-[10px] top-[214px]" data-node-id="132:1134" data-name="Dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot2} />
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[8px] left-[40px] rounded-[4px] top-[215px] w-[110px]" data-node-id="132:1135" data-name="Line" />
        <Toggle className="absolute h-[31px] left-[238px] top-[204px] w-[51px]" />
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[40px] top-[241px] w-[249px]" data-node-id="132:1139" data-name="Hairline" />
        <div className="absolute left-[18px] size-[10px] top-[258px]" data-node-id="132:1140" data-name="Dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot3} />
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[8px] left-[40px] rounded-[4px] top-[259px] w-[140px]" data-node-id="132:1141" data-name="Line" />
        <Toggle className="absolute h-[31px] left-[238px] top-[248px] w-[51px]" />
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[40px] top-[285px] w-[249px]" data-node-id="132:1145" data-name="Hairline" />
        <div className="absolute left-[18px] size-[10px] top-[302px]" data-node-id="132:1146" data-name="Dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot4} />
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[8px] left-[40px] rounded-[4px] top-[303px] w-[110px]" data-node-id="132:1147" data-name="Line" />
        <Toggle className="absolute h-[31px] left-[238px] top-[292px] w-[51px]" />
      </div>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[762px] w-[361px]" data-node-id="132:1151" data-name="CTA">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I132:1151;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I132:1151;131:621">
            Continue
          </p>
        </div>
      </a>
    </div>
  );
}