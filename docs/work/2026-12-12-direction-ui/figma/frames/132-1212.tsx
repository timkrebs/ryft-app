const assetPathPrefix = "https://www.figma.com/api/mcp/asset/4d5fa556-bfd3-497f-9caa-2ee27056dc68";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/b71c3570d201086b.svg`;
const imgAppIcon = `${assetPathPrefix}/89ed99554c0449fa.svg`;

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

export default function Onboarding10Notifications() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="132:1212" data-name="Onboarding 10 · Notifications">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="132:1213" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.8%] whitespace-nowrap" data-node-id="132:1214">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="132:1215" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="132:1216" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <Progress className="absolute h-[4px] left-[114.5px] top-[72px] w-[164px]" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="132:1235" data-name="Home indicator" />
      <div className="absolute bg-[var(--pure,white)] left-[168.5px] overflow-clip rounded-[18px] size-[56px] top-[104px]" data-node-id="132:1236" data-name="Icon tile">
        <div className="absolute left-[14px] overflow-clip size-[28px] top-[14px]" data-node-id="132:1237" data-name="Icon/bell">
          <div className="absolute inset-[20%_17.5%_12.5%_17.5%]" data-node-id="132:1238" data-name="Group">
            <div className="absolute inset-[-5.56%_-5.77%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[176px] tracking-[-2%] w-[329px]" data-node-id="132:1240">
        Stay on top of your day
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[220px] w-[313px]" data-node-id="132:1241">
        A morning summary and a wind-down reminder. Nothing else.
      </p>
      <div className="[word-break:break-word] absolute bg-[var(--carbon,#151515)] h-[416px] leading-[normal] left-[76px] not-italic overflow-clip rounded-[40px] top-[288px] w-[241px]" data-node-id="215:2334" data-name="Lock screen">
        <p className="-translate-x-1/2 absolute font-['Inter:Medium'] font-medium left-[120.5px] text-[#ffffffb3] text-[13px] text-center top-[46px] w-[241px]" data-node-id="215:2335">
          Tuesday 15 December
        </p>
        <p className="absolute font-['Inter:Semi_Bold'] font-semibold left-[67px] text-[52px] text-[color:var(--pure,white)] top-[64px] whitespace-nowrap" data-node-id="215:2336">
          9:41
        </p>
      </div>
      <div className="absolute h-[64px] left-[32px] top-[436px] w-[329px]" data-node-id="132:1242" data-name="Sample 1">
        <div className="absolute bg-[#ffffffe6] h-[64px] left-0 overflow-clip rounded-[20px] shadow-[0px_6px_18px_0px_#14141f1a] top-0 w-[329px]" data-node-id="I132:1242;131:864" data-name="Notification">
          <div className="absolute left-[12px] size-[36px] top-[14px]" data-node-id="I132:1242;131:865" data-name="App icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAppIcon} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[58px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[13px] whitespace-nowrap" data-node-id="I132:1242;131:867">
            Recovery is ready
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="I132:1242;131:868">
            82 % · a good day for a hard session.
          </p>
          <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[317px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[14px] whitespace-nowrap" data-node-id="I132:1242;131:869">
            now
          </p>
        </div>
      </div>
      <div className="absolute h-[64px] left-[32px] top-[512px] w-[329px]" data-node-id="132:1249" data-name="Sample 2">
        <div className="absolute bg-[#ffffffe6] h-[64px] left-0 overflow-clip rounded-[20px] shadow-[0px_6px_18px_0px_#14141f1a] top-0 w-[329px]" data-node-id="I132:1249;131:864" data-name="Notification">
          <div className="absolute left-[12px] size-[36px] top-[14px]" data-node-id="I132:1249;131:865" data-name="App icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAppIcon} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[58px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[13px] whitespace-nowrap" data-node-id="I132:1249;131:867">
            Time to wind down
          </p>
          <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="I132:1249;131:868">
            In bed by 22:50 for a full night.
          </p>
          <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[317px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[14px] whitespace-nowrap" data-node-id="I132:1249;131:869">
            now
          </p>
        </div>
      </div>
      <div className="absolute bg-gradient-to-b from-[#f2f2f400] h-[124px] left-0 to-[#f2f2f4] to-[85%] top-[590px] w-[393px]" data-node-id="215:2337" data-name="Fade" />
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[714px] w-[361px]" data-node-id="132:1256" data-name="CTA">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I132:1256;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I132:1256;131:621">
            Turn on notifications
          </p>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[44px] left-[16px] top-[774px] w-[361px]" data-node-id="132:1259" data-name="Quiet">
        <div className="absolute h-[44px] left-0 overflow-clip rounded-[22px] top-0 w-[361px]" data-node-id="I132:1259;131:629" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[180.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[13px] w-[361px]" data-node-id="I132:1259;131:630">
            Not now
          </p>
        </div>
      </a>
    </div>
  );
}
