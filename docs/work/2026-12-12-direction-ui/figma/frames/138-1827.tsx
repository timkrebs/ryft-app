const assetPathPrefix = "https://www.figma.com/api/mcp/asset/1b5bd95d-fc5c-4713-a0aa-fbffbff61e6f";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;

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

export default function ProfileLegalText() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="138:1827" data-name="Profile · Legal text">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="138:1828" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="138:1829">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="138:1830" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="138:1831" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="138:1843">
        Privacy policy
      </p>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="138:1844" data-name="Home indicator" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[24px] text-[color:var(--carbon,#151515)] top-[108px] tracking-[-0.36px] whitespace-nowrap" data-node-id="138:1845">
        Privacy policy
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[142px] whitespace-nowrap" data-node-id="138:1846">
        Version 17 Dec 2026
      </p>
      <div className="[word-break:break-word] absolute bg-[var(--pure,white)] h-[396px] left-[14px] not-italic overflow-clip rounded-[24px] top-[172px] w-[365px]" data-node-id="138:1847" data-name="Text">
        <p className="absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] text-[15px] text-[color:var(--carbon,#151515)] top-[18px] whitespace-nowrap" data-node-id="138:1848">
          1. What RYFT processes
        </p>
        <p className="absolute font-['Inter:Regular'] font-normal leading-[18px] left-[18px] text-[13px] text-[color:var(--muted,#6c6c73)] top-[42px] w-[329px]" data-node-id="138:1849">
          Sleep, heart rate, workouts and activity from Apple Health and connected devices, and only after you consent.
        </p>
        <p className="absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] text-[15px] text-[color:var(--carbon,#151515)] top-[114px] whitespace-nowrap" data-node-id="138:1850">
          2. Why
        </p>
        <p className="absolute font-['Inter:Regular'] font-normal leading-[18px] left-[18px] text-[13px] text-[color:var(--muted,#6c6c73)] top-[138px] w-[329px]" data-node-id="138:1851">
          To calculate your scores and show them to you. RYFT does not sell your data or use it for advertising.
        </p>
        <p className="absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] text-[15px] text-[color:var(--carbon,#151515)] top-[192px] whitespace-nowrap" data-node-id="138:1852">
          3. Your rights
        </p>
        <p className="absolute font-['Inter:Regular'] font-normal leading-[18px] left-[18px] text-[13px] text-[color:var(--muted,#6c6c73)] top-[216px] w-[329px]" data-node-id="138:1853">
          Access, export and deletion are available in Profile → Privacy and data.
        </p>
        <p className="absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] text-[15px] text-[color:var(--carbon,#151515)] top-[270px] whitespace-nowrap" data-node-id="138:1854">
          Placeholder
        </p>
        <p className="absolute font-['Inter:Regular'] font-normal leading-[18px] left-[18px] text-[13px] text-[color:var(--muted,#6c6c73)] top-[294px] w-[329px]" data-node-id="138:1855">
          This page stands for Privacy policy, Terms and Licences. The app loads the full legal text.
        </p>
      </div>
    </div>
  );
}