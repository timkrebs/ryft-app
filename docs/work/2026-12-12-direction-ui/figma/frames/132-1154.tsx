const assetPathPrefix = "https://www.figma.com/api/mcp/asset/abd60c8a-bdc3-453e-b5ab-5ef51286bccc";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgDone = `${assetPathPrefix}/3a8d7211f10c1421.svg`;
const imgGroup1 = `${assetPathPrefix}/c1f61d6290b20784.svg`;
const imgGroup2 = `${assetPathPrefix}/1b25cffb069d49e3.svg`;
const imgGroup3 = `${assetPathPrefix}/fab5741d205fc0af.svg`;
const imgGroup4 = `${assetPathPrefix}/25af6221d0ced444.svg`;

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

export default function Onboarding9Connected() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="132:1154" data-name="Onboarding 9 · Connected">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="132:1155" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="132:1156">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="132:1157" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="132:1158" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <Progress className="absolute h-[4px] left-[114.5px] top-[72px] w-[164px]" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="132:1177" data-name="Home indicator" />
      <div className="absolute left-[160.5px] size-[72px] top-[112px]" data-node-id="132:1178" data-name="Done">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDone} />
      </div>
      <div className="absolute left-[178.5px] overflow-clip size-[36px] top-[130px]" data-node-id="132:1179" data-name="Icon/check">
        <div className="absolute inset-[27.5%_20%]" data-node-id="132:1180" data-name="Group">
          <div className="absolute inset-[-11.11%_-8.33%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup1} />
          </div>
        </div>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[204px] tracking-[-0.56px] w-[329px]" data-node-id="132:1182">
        Connected
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[248px] w-[313px]" data-node-id="132:1183">
        Here is what RYFT found on your iPhone.
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[156px] left-[16px] overflow-clip rounded-[24px] top-[294px] w-[361px]" data-node-id="132:1184" data-name="Found">
        <div className="absolute bg-[#7862e924] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="132:1185" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="132:1186" data-name="Icon/moon">
            <div className="absolute inset-[20%_20%_15.46%_15.46%]" data-node-id="132:1187" data-name="Group">
              <div className="absolute inset-[-6.2%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup2} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="132:1189">
          Nights of sleep
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[327px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="132:1190">
          42
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[287px]" data-node-id="132:1191" data-name="Hairline" />
        <div className="absolute bg-[#ff633424] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="132:1192" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="132:1193" data-name="Icon/dumbbell">
            <div className="absolute inset-[30%_15%]" data-node-id="132:1194" data-name="Group">
              <div className="absolute inset-[-10%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="132:1196">
          Workouts
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[323px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[70px] whitespace-nowrap" data-node-id="132:1197">
          118
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[103px] w-[287px]" data-node-id="132:1198" data-name="Hairline" />
        <div className="absolute bg-[#24a56724] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[114px]" data-node-id="132:1199" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="132:1200" data-name="Icon/heart">
            <div className="absolute inset-[22.9%_17.46%_17.5%_17.46%]" data-node-id="132:1201" data-name="Group">
              <div className="absolute inset-[-6.71%_-6.15%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[121px] whitespace-nowrap" data-node-id="132:1203">
          Days of heart rate
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[327px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[122px] whitespace-nowrap" data-node-id="132:1204">
          90
        </p>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[466px] w-[313px]" data-node-id="132:1205">
        Your scores sharpen over your first 7 nights.
      </p>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[690px] w-[361px]" data-node-id="132:1206" data-name="CTA">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I132:1206;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I132:1206;131:621">
            Continue
          </p>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[754px] w-[361px]" data-node-id="132:1209" data-name="Secondary">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I132:1209;131:623" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[179.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[18px] w-[361px]" data-node-id="I132:1209;131:624">
            Connect another device
          </p>
        </div>
      </a>
    </div>
  );
}