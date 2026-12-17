const assetPathPrefix = "https://www.figma.com/api/mcp/asset/0ffe2677-9465-4935-a717-838c5efc23fa";
const imgStateOn = `${assetPathPrefix}/3e1218127ebf8f0b.svg`;
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/ffc16317d9b8629a.svg`;
const imgGroup2 = `${assetPathPrefix}/8ab359fe69afbbe5.svg`;
const imgGroup3 = `${assetPathPrefix}/6e3efdb5c701e02d.svg`;
const imgGroup4 = `${assetPathPrefix}/fb383d9af36a685b.svg`;
const imgGroup5 = `${assetPathPrefix}/81233bf7547f2a6c.svg`;
const imgGroup6 = `${assetPathPrefix}/3351e802023a1e29.svg`;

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

export default function WorkoutSummary() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="176:2324" data-name="Workout · Summary">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="176:2325" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="176:2326">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="176:2327" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="176:2328" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="176:2340">
        Workout summary
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[22px] not-italic text-[28px] text-[color:var(--carbon,#151515)] top-[106px] tracking-[-0.56px] whitespace-nowrap" data-node-id="176:2341">
        Strength · Upper Body
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[144px] whitespace-nowrap" data-node-id="176:2342">
        Sat, Dec 12 · 18:00 – 18:55
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[178px] w-[178px]" data-node-id="176:2343" data-name="Duration">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="176:2344" data-name="Icon/clock">
          <div className="absolute inset-[15%]" data-node-id="176:2345" data-name="Group">
            <div className="absolute inset-[-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="176:2348">
          Duration
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="176:2349">
          55
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[40px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="176:2350">
          min
        </p>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[76px] left-[201px] overflow-clip rounded-[24px] top-[178px] w-[178px]" data-node-id="176:2351" data-name="Effort">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="176:2352" data-name="Icon/gauge">
          <div className="absolute inset-[16.97%_15%_30%_15%]" data-node-id="176:2353" data-name="Group">
            <div className="absolute inset-[-7.54%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[11px] whitespace-nowrap" data-node-id="176:2356">
          Effort
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] text-left top-[39px] whitespace-nowrap" data-node-id="176:2357">
          7
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[28px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[46px] whitespace-nowrap" data-node-id="176:2358">
          of 10
        </p>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[264px] w-[178px]" data-node-id="176:2359" data-name="Total sets">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="176:2360" data-name="Icon/dumbbell">
          <div className="absolute inset-[30%_15%]" data-node-id="176:2361" data-name="Group">
            <div className="absolute inset-[-10%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="176:2363">
          Total sets
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="176:2364">
          14
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[201px] overflow-clip rounded-[24px] top-[264px] w-[178px]" data-node-id="176:2365" data-name="Volume">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="176:2366" data-name="Icon/scale">
          <div className="absolute inset-[15%]" data-node-id="176:2367" data-name="Group">
            <div className="absolute inset-[-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup4} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="176:2370">
          Volume
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="176:2371">
          7,420
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[66px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="176:2372">
          kg
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[148px] left-[14px] overflow-clip rounded-[24px] top-[350px] w-[365px]" data-node-id="176:2373" data-name="Personal records">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="176:2374">
          Personal records
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[54px]" data-node-id="176:2375" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="176:2376" data-name="Icon/star">
            <div className="absolute inset-[15%_15%_19.5%_15%]" data-node-id="176:2377" data-name="Group">
              <div className="absolute inset-[-6.11%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[61px] whitespace-nowrap" data-node-id="176:2379">
          Bench press
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[349px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-right top-[62px] whitespace-nowrap" data-node-id="176:2380">
          62.5 kg × 8
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[95px] w-[291px]" data-node-id="176:2381" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[106px]" data-node-id="176:2382" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="176:2383" data-name="Icon/star">
            <div className="absolute inset-[15%_15%_19.5%_15%]" data-node-id="176:2384" data-name="Group">
              <div className="absolute inset-[-6.11%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[113px] whitespace-nowrap" data-node-id="176:2386">
          Barbell row
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[349px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-right top-[114px] whitespace-nowrap" data-node-id="176:2387">
          70 kg × 6
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[58px] left-[14px] overflow-clip rounded-[20px] top-[508px] w-[365px]" data-node-id="176:2388" data-name="Banner">
        <div className="absolute bg-[#ff633421] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="176:2389" data-name="Icon tile">
          <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="176:2390" data-name="Icon/pulse">
            <div className="absolute inset-[30%_10%]" data-node-id="176:2391" data-name="Group">
              <div className="absolute inset-[-10%_-5%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup6} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="176:2393">
          Strain is being scored
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[31px] whitespace-nowrap" data-node-id="176:2394">
          It appears on Today after the next sync.
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[52px] left-[14px] overflow-clip rounded-[20px] top-[576px] w-[365px]" data-node-id="176:2395" data-name="Apple Health">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="176:2396">
          Save to Apple Health
        </p>
        <Toggle className="absolute h-[31px] left-[298px] top-[11px] w-[51px]" />
      </div>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[714px] w-[361px]" data-node-id="176:2400" data-name="Button/Primary">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I176:2400;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I176:2400;131:621">
            Done
          </p>
        </div>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="176:2403" data-name="Home indicator" />
    </div>
  );
}
