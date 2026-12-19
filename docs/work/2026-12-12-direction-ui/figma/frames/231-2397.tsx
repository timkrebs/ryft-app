const assetPathPrefix = "https://www.figma.com/api/mcp/asset/9422c5b2-918f-4110-ab02-0267d80f7da5";
const imgStateOff = `${assetPathPrefix}/2213345b8902d137.svg`;
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/ba4f0f73069a6f5a.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgGroup1 = `${assetPathPrefix}/b05bb79e18a5769c.svg`;
const imgGroup2 = `${assetPathPrefix}/2fbb60308ce1b305.svg`;
const imgGroup3 = `${assetPathPrefix}/6e3efdb5c701e02d.svg`;
const imgGroup4 = `${assetPathPrefix}/5caa96ecd78f3fc2.svg`;
const imgGroup5 = `${assetPathPrefix}/8cc0c1051a35f730.svg`;
const imgGroup6 = `${assetPathPrefix}/65432caf2283bd3a.svg`;
const imgGroup7 = `${assetPathPrefix}/76192abce4cbd045.svg`;
const imgGroup8 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgClose = `${assetPathPrefix}/3fdf63344a964781.svg`;
const imgGroup9 = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgGroup10 = `${assetPathPrefix}/19b10b053afb5800.svg`;
const imgGroup11 = `${assetPathPrefix}/922db932a8ff6ccf.svg`;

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

type CircleButtonProps = {
  className?: string;
  icon?: "More";
};

function CircleButton({ className, icon = "More" }: CircleButtonProps) {
  return (
    <div className={className || "relative size-[40px]"} data-node-id="131:642">
      <div className="absolute left-0 size-[40px] top-0" data-node-id="131:643" data-name="Glass">
        <div className="absolute inset-[-40%_-60%_-80%_-60%]">
          <img alt="" className="block max-w-none size-full" src={imgGlass} />
        </div>
      </div>
      <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:644" data-name="Icon/more">
        <div className="absolute inset-[47%_22%]" data-node-id="131:645" data-name="Group">
          <div className="absolute inset-[-66.67%_-7.14%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup} />
          </div>
        </div>
      </div>
    </div>
  );
}

export default function WorkoutAddExerciseReplace() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="231:2397" data-name="Workout · Add exercise · Replace">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="231:2398" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <a className="absolute backdrop-blur-[12px] bg-[#ffffffb8] block border border-[#ffffffe6] border-solid cursor-pointer left-[16px] overflow-clip rounded-[20px] shadow-[0px_8px_24px_0px_#14141f1f] size-[40px] top-[54px]" data-node-id="231:2407" data-name="Minimise">
        <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="231:2408" data-name="Icon/down">
          <div className="absolute bottom-[35%] left-1/4 right-1/4 top-[40%]" data-node-id="231:2409" data-name="Group">
            <div className="absolute inset-[-16%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </a>
      <CircleButton className="absolute block cursor-pointer left-[337px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="231:2412">
        Strength · Upper Body
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[52px] text-[color:var(--carbon,#151515)] text-center top-[106px] tracking-[-1.56px] whitespace-nowrap" data-node-id="231:2413">
        24:18
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[170px] whitespace-nowrap" data-node-id="231:2414">
        Duration
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[204px] w-[178px]" data-node-id="231:2415" data-name="Heart rate">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="231:2416" data-name="Icon/heart">
          <div className="absolute inset-[22.9%_17.46%_17.5%_17.46%]" data-node-id="231:2417" data-name="Group">
            <div className="absolute inset-[-6.71%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="231:2419">
          Heart rate
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="231:2420">
          132
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[49px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="231:2421">
          bpm
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[201px] overflow-clip rounded-[24px] top-[204px] w-[178px]" data-node-id="231:2422" data-name="Volume">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="231:2423" data-name="Icon/dumbbell">
          <div className="absolute inset-[30%_15%]" data-node-id="231:2424" data-name="Group">
            <div className="absolute inset-[-10%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="231:2426">
          Volume
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="231:2427">
          2,840
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[69px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="231:2428">
          kg
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[330px] left-[14px] overflow-clip rounded-[24px] top-[290px] w-[365px]" data-node-id="231:2429" data-name="Exercise">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[16px] whitespace-nowrap" data-node-id="231:2430">
          Bench press
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[42px] whitespace-nowrap" data-node-id="231:2431">
          Exercise 2 of 5 · last time 60 kg × 8
        </p>
        <div className="absolute left-[331px] overflow-clip size-[20px] top-[18px]" data-node-id="231:2432" data-name="Icon/more">
          <div className="absolute inset-[47%_22%]" data-node-id="231:2433" data-name="Group">
            <div className="absolute inset-[-66.67%_-7.14%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[72px] whitespace-nowrap" data-node-id="231:2437">
          Set
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[126.5px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[72px] whitespace-nowrap" data-node-id="231:2438">
          kg
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[226.5px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[72px] whitespace-nowrap" data-node-id="231:2439">
          Reps
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[100px]" data-node-id="231:2440" data-name="Set 1">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="231:2441">
            1
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[98px] w-[84px]" data-node-id="231:2442" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2443">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[98px] w-[84px]" data-node-id="231:2444" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2445">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--carbon,#151515)] left-[301px] overflow-clip rounded-[20px] size-[40px] top-[96px]" data-node-id="231:2446" data-name="Check">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="231:2447" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="231:2448" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[148px]" data-node-id="231:2450" data-name="Set 2">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="231:2451">
            2
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[36px] left-[84px] overflow-clip rounded-[12px] top-[146px] w-[84px]" data-node-id="231:2452" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[40.5px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[7.5px] whitespace-nowrap" data-node-id="231:2453">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[36px] left-[184px] overflow-clip rounded-[12px] top-[146px] w-[84px]" data-node-id="231:2454" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[40.5px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[7.5px] whitespace-nowrap" data-node-id="231:2455">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--volt,#d1fa38)] left-[301px] overflow-clip rounded-[20px] size-[40px] top-[144px]" data-node-id="231:2456" data-name="Check">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="231:2457" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="231:2458" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[196px]" data-node-id="231:2460" data-name="Set 3">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="231:2461">
            3
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[194px] w-[84px]" data-node-id="231:2462" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2463">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[194px] w-[84px]" data-node-id="231:2464" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2465">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--hairline,#e4e4e8)] border-solid left-[301px] rounded-[20px] size-[40px] top-[192px]" data-node-id="231:2466" data-name="Check" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[244px]" data-node-id="231:2467" data-name="Set 4">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="231:2468">
            4
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[242px] w-[84px]" data-node-id="231:2469" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2470">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[242px] w-[84px]" data-node-id="231:2471" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2472">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--hairline,#e4e4e8)] border-solid left-[301px] rounded-[20px] size-[40px] top-[240px]" data-node-id="231:2473" data-name="Check" />
        <div className="absolute content-stretch flex gap-[6px] items-center left-[18px] top-[292px]" data-node-id="231:2474" data-name="Add set">
          <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="231:2475" data-name="Icon/plus">
            <div className="absolute inset-[20%]" data-node-id="231:2476" data-name="Group">
              <div className="absolute inset-[-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup6} />
              </div>
            </div>
          </div>
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="231:2478">
            Add set
          </p>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[60px] left-[14px] overflow-clip rounded-[20px] top-[630px] w-[365px]" data-node-id="231:2479" data-name="Next exercise">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[14px]" data-node-id="231:2480" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="231:2481" data-name="Icon/dumbbell">
            <div className="absolute inset-[30%_15%]" data-node-id="231:2482" data-name="Group">
              <div className="absolute inset-[-10%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup7} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="231:2484">
          Overhead press
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="231:2485">
          Next · 3 sets
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[22px]" data-node-id="231:2486" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="231:2487" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup8} />
            </div>
          </div>
        </div>
      </div>
      <a className="absolute bg-[var(--pure,white)] block border border-[var(--hairline,#e4e4e8)] border-solid cursor-pointer h-[56px] left-[16px] overflow-clip rounded-[28px] top-[714px] w-[172px]" data-node-id="231:2489" data-name="Rest button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[85px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[18px] w-[172px]" data-node-id="231:2490">
          Rest timer
        </p>
      </a>
      <a className="absolute bg-[var(--volt,#d1fa38)] block cursor-pointer h-[56px] left-[205px] overflow-clip rounded-[28px] top-[714px] w-[172px]" data-node-id="231:2491" data-name="Finish button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[86px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[172px]" data-node-id="231:2492">
          Finish
        </p>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="231:2493" data-name="Home indicator" />
      <a className="absolute bg-[#1515155c] block cursor-pointer h-[852px] left-0 top-0 w-[393px]" data-node-id="231:2501" data-name="Dim" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="231:2399">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="231:2400" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="231:2401" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute backdrop-blur-[15px] bg-[#f2f2f4f0] h-[612px] left-0 overflow-clip rounded-tl-[34px] rounded-tr-[34px] shadow-[0px_-10px_36px_0px_#14141f29] top-[240px] w-[393px]" data-node-id="231:2502" data-name="Replace sheet">
        <a className="absolute block cursor-pointer h-[76px] left-0 top-0 w-[393px]" data-node-id="231:2504" data-name="Sheet header">
          <div className="absolute bg-[#1515152e] h-[5px] left-[178.5px] rounded-[2.5px] top-[8px] w-[36px]" data-node-id="I231:2504;131:911" data-name="Grabber" />
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[24px] text-[color:var(--carbon,#151515)] text-left top-[28px] tracking-[-0.36px] whitespace-nowrap" data-node-id="I231:2504;131:912">
            Replace Bench press
          </p>
          <div className="absolute left-[335px] size-[36px] top-[28px]" data-node-id="I231:2504;131:913" data-name="Close">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgClose} />
          </div>
          <div className="absolute left-[343px] overflow-clip size-[20px] top-[36px]" data-node-id="I231:2504;131:914" data-name="Icon/x">
            <div className="absolute inset-1/4" data-node-id="I231:2504;131:915" data-name="Group">
              <div className="absolute inset-[-8%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup9} />
              </div>
            </div>
          </div>
        </a>
        <div className="absolute content-stretch flex flex-col gap-[12px] items-start left-[16px] top-[84px] w-[361px]" data-node-id="231:2511" data-name="Content">
          <div className="backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[52px] overflow-clip relative rounded-[26px] shadow-[0px_8px_24px_0px_#14141f1f] shrink-0 w-full" data-node-id="231:2512" data-name="Search">
            <div className="absolute left-[17px] overflow-clip size-[20px] top-[15px]" data-node-id="231:2513" data-name="Icon/search">
              <div className="absolute inset-[20%_17.5%_17.5%_20%]" data-node-id="231:2514" data-name="Group">
                <div className="absolute inset-[-6.4%]">
                  <img alt="" className="block max-w-none size-full" src={imgGroup10} />
                </div>
              </div>
            </div>
            <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[47px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[16px] whitespace-nowrap" data-node-id="231:2517">
              Search exercises
            </p>
          </div>
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="231:2518">
            Similar
          </p>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col items-start overflow-clip relative rounded-[24px] shrink-0 w-full" data-node-id="231:2519" data-name="Similar">
            <a className="content-stretch cursor-pointer flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="231:2520" data-name="Exercise row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:2521" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="231:2522" data-name="Icon/dumbbell">
                  <div className="absolute inset-[30%_15%]" data-node-id="231:2523" data-name="Group">
                    <div className="absolute inset-[-10%_-5.71%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup7} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative text-left" data-node-id="231:2525" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="231:2526">
                  Incline bench press
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="231:2527">
                  Chest
                </p>
              </div>
            </a>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="231:2528" data-name="Hairline" />
            <a className="content-stretch cursor-pointer flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="231:2529" data-name="Exercise row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:2530" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="231:2531" data-name="Icon/dumbbell">
                  <div className="absolute inset-[30%_15%]" data-node-id="231:2532" data-name="Group">
                    <div className="absolute inset-[-10%_-5.71%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup7} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative text-left" data-node-id="231:2534" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="231:2535">
                  Dumbbell bench press
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="231:2536">
                  Chest
                </p>
              </div>
            </a>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="231:2537" data-name="Hairline" />
            <a className="content-stretch cursor-pointer flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="231:2538" data-name="Exercise row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:2539" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="231:2540" data-name="Icon/dumbbell">
                  <div className="absolute inset-[30%_15%]" data-node-id="231:2541" data-name="Group">
                    <div className="absolute inset-[-10%_-5.71%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup7} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative text-left" data-node-id="231:2543" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="231:2544">
                  Push-up
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="231:2545">
                  Chest
                </p>
              </div>
            </a>
          </div>
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="231:2546">
            All exercises
          </p>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col items-start overflow-clip relative rounded-[24px] shrink-0 w-full" data-node-id="231:2547" data-name="All exercises">
            <a className="content-stretch cursor-pointer flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="231:2548" data-name="Exercise row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:2549" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="231:2550" data-name="Icon/dumbbell">
                  <div className="absolute inset-[30%_15%]" data-node-id="231:2551" data-name="Group">
                    <div className="absolute inset-[-10%_-5.71%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup7} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative text-left" data-node-id="231:2553" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="231:2554">
                  Back squat
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="231:2555">
                  Legs
                </p>
              </div>
            </a>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="231:2556" data-name="Hairline" />
            <a className="content-stretch cursor-pointer flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="231:2557" data-name="Exercise row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:2558" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="231:2559" data-name="Icon/dumbbell">
                  <div className="absolute inset-[30%_15%]" data-node-id="231:2560" data-name="Group">
                    <div className="absolute inset-[-10%_-5.71%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup7} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative text-left" data-node-id="231:2562" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="231:2563">
                  Barbell row
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="231:2564">
                  Upper back
                </p>
              </div>
            </a>
          </div>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col items-start overflow-clip relative rounded-[24px] shrink-0 w-full" data-node-id="231:2565" data-name="Plan">
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[15px] relative shrink-0 w-full" data-node-id="231:2566" data-name="List row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:2567" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="231:2568" data-name="Icon/calendar">
                  <div className="absolute inset-[15%_17.5%_17.5%_17.5%]" data-node-id="231:2569" data-name="Group">
                    <div className="absolute inset-[-5.93%_-6.15%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup11} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="content-stretch flex flex-[1_0_0] flex-col items-start min-w-px relative" data-node-id="231:2572" data-name="Text">
                <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="231:2573">
                  Also change the plan
                </p>
              </div>
              <Toggle className="h-[31px] relative shrink-0 w-[51px]" />
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
