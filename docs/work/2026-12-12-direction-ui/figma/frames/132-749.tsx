const assetPathPrefix = "https://www.figma.com/api/mcp/asset/b002d696-ea13-4a94-add9-6eb40d827b34";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/0dc6409514044605.svg`;

type ProgressProps = {
  className?: string;
  step?: "2";
};

function Progress({ className, step = "2" }: ProgressProps) {
  return (
    <div className={className || "h-[4px] relative w-[164px]"} data-node-id="131:687">
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-0 rounded-[2px] top-0 w-[24px]" data-node-id="131:688" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[28px] rounded-[2px] top-0 w-[24px]" data-node-id="131:689" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[56px] rounded-[2px] top-0 w-[24px]" data-node-id="131:690" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[84px] rounded-[2px] top-0 w-[24px]" data-node-id="131:691" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[112px] rounded-[2px] top-0 w-[24px]" data-node-id="131:692" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[140px] rounded-[2px] top-0 w-[24px]" data-node-id="131:693" data-name="Tick" />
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

export default function Onboarding3Consent() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="132:749" data-name="Onboarding 3 · Consent">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="132:750" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="132:751">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="132:752" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="132:753" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <Progress className="absolute h-[4px] left-[114.5px] top-[72px] w-[164px]" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="132:772" data-name="Home indicator" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[116px] tracking-[-0.56px] w-[329px]" data-node-id="132:773">
        Your health data, your consent
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[194px] w-[313px]" data-node-id="132:774">
        RYFT needs your permission to process health data. Nothing syncs before you agree.
      </p>
      <div className="absolute h-[68px] left-[16px] top-[288px] w-[361px]" data-node-id="132:775" data-name="Option Process my health data">
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[68px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I132:775;131:773" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[12.5px] whitespace-nowrap" data-node-id="I132:775;131:774">
            Process my health data
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[36.5px] whitespace-nowrap" data-node-id="I132:775;131:775">
            Needed to calculate your scores.
          </p>
          <div className="absolute bg-[var(--carbon,#151515)] left-[317.5px] rounded-[7px] size-[24px] top-[20.5px]" data-node-id="I132:775;131:776" data-name="Mark" />
          <div className="absolute left-[321.5px] overflow-clip size-[16px] top-[24.5px]" data-node-id="I132:775;131:777" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="I132:775;131:778" data-name="Group">
              <div className="absolute inset-[-12.22%_-9.17%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
      </div>
      <div className="absolute h-[68px] left-[16px] top-[364px] w-[361px]" data-node-id="132:783" data-name="Option Share anonymous usage data">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[68px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I132:783;131:761" data-name="Row">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[13px] whitespace-nowrap" data-node-id="I132:783;131:762">
            Share anonymous usage data
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[17px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[37px] whitespace-nowrap" data-node-id="I132:783;131:763">
            Optional. Helps improve RYFT.
          </p>
          <div className="absolute border-[#c9c9cf] border-[1.5px] border-solid left-[318px] rounded-[7px] size-[24px] top-[21px]" data-node-id="I132:783;131:764" data-name="Mark" />
        </div>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[18px] left-[196.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[452px] w-[313px]" data-node-id="132:788">
        You can withdraw either one in Profile → Privacy and data.
      </p>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[714px] w-[361px]" data-node-id="132:789" data-name="CTA">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I132:789;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I132:789;131:621">
            Agree and continue
          </p>
        </div>
      </a>
      <div className="absolute h-[44px] left-[16px] top-[774px] w-[361px]" data-node-id="132:792" data-name="Quiet">
        <div className="absolute h-[44px] left-0 overflow-clip rounded-[22px] top-0 w-[361px]" data-node-id="I132:792;131:629" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[180.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[13px] w-[361px]" data-node-id="I132:792;131:630">
            Read the privacy policy
          </p>
        </div>
      </div>
    </div>
  );
}