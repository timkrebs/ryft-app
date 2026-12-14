const assetPathPrefix = "https://www.figma.com/api/mcp/asset/210c4cd5-438e-415e-a97a-f44913771bfb";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgMark = `${assetPathPrefix}/99e561ea0cacf3ae.svg`;
const imgMark1 = `${assetPathPrefix}/94221c80cb3c204a.svg`;
const imgGroup1 = `${assetPathPrefix}/0dc6409514044605.svg`;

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

export default function ProfileGoal() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="138:1175" data-name="Profile · Goal">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="138:1176" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="138:1177">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="138:1178" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="138:1179" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="138:1191">
        Goal
      </p>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="138:1192" data-name="Home indicator" />
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[104px] w-[349px]" data-node-id="138:1193">
        RYFT shapes your daily recommendation around it.
      </p>
      <div className="absolute h-[56px] left-[16px] top-[136px] w-[361px]" data-node-id="138:1194" data-name="Option Get fitter">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I138:1194;131:733" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="I138:1194;131:734">
            Get fitter
          </p>
          <div className="absolute left-[318px] size-[24px] top-[15px]" data-node-id="I138:1194;131:735" data-name="Mark">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMark} />
          </div>
        </div>
      </div>
      <div className="absolute h-[56px] left-[16px] top-[200px] w-[361px]" data-node-id="138:1198" data-name="Option Build strength">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I138:1198;131:733" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="I138:1198;131:734">
            Build strength
          </p>
          <div className="absolute left-[318px] size-[24px] top-[15px]" data-node-id="I138:1198;131:735" data-name="Mark">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMark} />
          </div>
        </div>
      </div>
      <div className="absolute h-[56px] left-[16px] top-[264px] w-[361px]" data-node-id="138:1202" data-name="Option Prepare for an event">
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I138:1202;131:742" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[16.5px] whitespace-nowrap" data-node-id="I138:1202;131:743">
            Prepare for an event
          </p>
          <div className="absolute left-[317.5px] size-[24px] top-[14.5px]" data-node-id="I138:1202;131:744" data-name="Mark">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMark1} />
          </div>
          <div className="absolute left-[321.5px] overflow-clip size-[16px] top-[18.5px]" data-node-id="I138:1202;131:745" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="I138:1202;131:746" data-name="Group">
              <div className="absolute inset-[-12.22%_-9.17%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
      </div>
      <div className="absolute h-[56px] left-[16px] top-[328px] w-[361px]" data-node-id="138:1209" data-name="Option Sleep and recover better">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I138:1209;131:733" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="I138:1209;131:734">
            Sleep and recover better
          </p>
          <div className="absolute left-[318px] size-[24px] top-[15px]" data-node-id="I138:1209;131:735" data-name="Mark">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMark} />
          </div>
        </div>
      </div>
      <div className="absolute h-[56px] left-[16px] top-[392px] w-[361px]" data-node-id="138:1213" data-name="Option Stay healthy">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I138:1213;131:733" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="I138:1213;131:734">
            Stay healthy
          </p>
          <div className="absolute left-[318px] size-[24px] top-[15px]" data-node-id="I138:1213;131:735" data-name="Mark">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMark} />
          </div>
        </div>
      </div>
    </div>
  );
}