const assetPathPrefix = "https://www.figma.com/api/mcp/asset/97d00605-82cd-45ab-8856-e1472a3ccc21";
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

export default function WorkoutAddExerciseLoading() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="231:2577" data-name="Workout · Add exercise · Loading">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="231:2578" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <a className="absolute backdrop-blur-[12px] bg-[#ffffffb8] block border border-[#ffffffe6] border-solid cursor-pointer left-[16px] overflow-clip rounded-[20px] shadow-[0px_8px_24px_0px_#14141f1f] size-[40px] top-[54px]" data-node-id="231:2587" data-name="Minimise">
        <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="231:2588" data-name="Icon/down">
          <div className="absolute bottom-[35%] left-1/4 right-1/4 top-[40%]" data-node-id="231:2589" data-name="Group">
            <div className="absolute inset-[-16%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </a>
      <CircleButton className="absolute block cursor-pointer left-[337px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="231:2592">
        Strength · Upper Body
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[52px] text-[color:var(--carbon,#151515)] text-center top-[106px] tracking-[-1.56px] whitespace-nowrap" data-node-id="231:2593">
        24:18
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[170px] whitespace-nowrap" data-node-id="231:2594">
        Duration
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[204px] w-[178px]" data-node-id="231:2595" data-name="Heart rate">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="231:2596" data-name="Icon/heart">
          <div className="absolute inset-[22.9%_17.46%_17.5%_17.46%]" data-node-id="231:2597" data-name="Group">
            <div className="absolute inset-[-6.71%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="231:2599">
          Heart rate
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="231:2600">
          132
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[49px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="231:2601">
          bpm
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[201px] overflow-clip rounded-[24px] top-[204px] w-[178px]" data-node-id="231:2602" data-name="Volume">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="231:2603" data-name="Icon/dumbbell">
          <div className="absolute inset-[30%_15%]" data-node-id="231:2604" data-name="Group">
            <div className="absolute inset-[-10%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="231:2606">
          Volume
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="231:2607">
          2,840
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[69px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="231:2608">
          kg
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[330px] left-[14px] overflow-clip rounded-[24px] top-[290px] w-[365px]" data-node-id="231:2609" data-name="Exercise">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[16px] whitespace-nowrap" data-node-id="231:2610">
          Bench press
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[42px] whitespace-nowrap" data-node-id="231:2611">
          Exercise 2 of 5 · last time 60 kg × 8
        </p>
        <div className="absolute left-[331px] overflow-clip size-[20px] top-[18px]" data-node-id="231:2612" data-name="Icon/more">
          <div className="absolute inset-[47%_22%]" data-node-id="231:2613" data-name="Group">
            <div className="absolute inset-[-66.67%_-7.14%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[72px] whitespace-nowrap" data-node-id="231:2617">
          Set
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[126.5px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[72px] whitespace-nowrap" data-node-id="231:2618">
          kg
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[226.5px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[72px] whitespace-nowrap" data-node-id="231:2619">
          Reps
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[100px]" data-node-id="231:2620" data-name="Set 1">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="231:2621">
            1
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[98px] w-[84px]" data-node-id="231:2622" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2623">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[98px] w-[84px]" data-node-id="231:2624" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2625">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--carbon,#151515)] left-[301px] overflow-clip rounded-[20px] size-[40px] top-[96px]" data-node-id="231:2626" data-name="Check">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="231:2627" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="231:2628" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[148px]" data-node-id="231:2630" data-name="Set 2">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="231:2631">
            2
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[36px] left-[84px] overflow-clip rounded-[12px] top-[146px] w-[84px]" data-node-id="231:2632" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[40.5px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[7.5px] whitespace-nowrap" data-node-id="231:2633">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[36px] left-[184px] overflow-clip rounded-[12px] top-[146px] w-[84px]" data-node-id="231:2634" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[40.5px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[7.5px] whitespace-nowrap" data-node-id="231:2635">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--volt,#d1fa38)] left-[301px] overflow-clip rounded-[20px] size-[40px] top-[144px]" data-node-id="231:2636" data-name="Check">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="231:2637" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="231:2638" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[196px]" data-node-id="231:2640" data-name="Set 3">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="231:2641">
            3
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[194px] w-[84px]" data-node-id="231:2642" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2643">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[194px] w-[84px]" data-node-id="231:2644" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2645">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--hairline,#e4e4e8)] border-solid left-[301px] rounded-[20px] size-[40px] top-[192px]" data-node-id="231:2646" data-name="Check" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[244px]" data-node-id="231:2647" data-name="Set 4">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="231:2648">
            4
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[242px] w-[84px]" data-node-id="231:2649" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2650">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[242px] w-[84px]" data-node-id="231:2651" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2652">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--hairline,#e4e4e8)] border-solid left-[301px] rounded-[20px] size-[40px] top-[240px]" data-node-id="231:2653" data-name="Check" />
        <div className="absolute content-stretch flex gap-[6px] items-center left-[18px] top-[292px]" data-node-id="231:2654" data-name="Add set">
          <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="231:2655" data-name="Icon/plus">
            <div className="absolute inset-[20%]" data-node-id="231:2656" data-name="Group">
              <div className="absolute inset-[-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup6} />
              </div>
            </div>
          </div>
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="231:2658">
            Add set
          </p>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[60px] left-[14px] overflow-clip rounded-[20px] top-[630px] w-[365px]" data-node-id="231:2659" data-name="Next exercise">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[14px]" data-node-id="231:2660" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="231:2661" data-name="Icon/dumbbell">
            <div className="absolute inset-[30%_15%]" data-node-id="231:2662" data-name="Group">
              <div className="absolute inset-[-10%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup7} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="231:2664">
          Overhead press
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="231:2665">
          Next · 3 sets
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[22px]" data-node-id="231:2666" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="231:2667" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup8} />
            </div>
          </div>
        </div>
      </div>
      <a className="absolute bg-[var(--pure,white)] block border border-[var(--hairline,#e4e4e8)] border-solid cursor-pointer h-[56px] left-[16px] overflow-clip rounded-[28px] top-[714px] w-[172px]" data-node-id="231:2669" data-name="Rest button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[85px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[18px] w-[172px]" data-node-id="231:2670">
          Rest timer
        </p>
      </a>
      <a className="absolute bg-[var(--volt,#d1fa38)] block cursor-pointer h-[56px] left-[205px] overflow-clip rounded-[28px] top-[714px] w-[172px]" data-node-id="231:2671" data-name="Finish button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[86px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[172px]" data-node-id="231:2672">
          Finish
        </p>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="231:2673" data-name="Home indicator" />
      <a className="absolute bg-[#1515155c] block cursor-pointer h-[852px] left-0 top-0 w-[393px]" data-node-id="231:2681" data-name="Dim" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="231:2579">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="231:2580" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="231:2581" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute backdrop-blur-[15px] bg-[#f2f2f4f0] h-[547px] left-0 overflow-clip rounded-tl-[34px] rounded-tr-[34px] shadow-[0px_-10px_36px_0px_#14141f29] top-[305px] w-[393px]" data-node-id="231:2682" data-name="Add exercise sheet">
        <a className="absolute block cursor-pointer h-[76px] left-0 top-0 w-[393px]" data-node-id="231:2684" data-name="Sheet header">
          <div className="absolute bg-[#1515152e] h-[5px] left-[178.5px] rounded-[2.5px] top-[8px] w-[36px]" data-node-id="I231:2684;131:911" data-name="Grabber" />
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[24px] text-[color:var(--carbon,#151515)] text-left top-[28px] tracking-[-0.36px] whitespace-nowrap" data-node-id="I231:2684;131:912">
            Add exercise
          </p>
          <div className="absolute left-[335px] size-[36px] top-[28px]" data-node-id="I231:2684;131:913" data-name="Close">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgClose} />
          </div>
          <div className="absolute left-[343px] overflow-clip size-[20px] top-[36px]" data-node-id="I231:2684;131:914" data-name="Icon/x">
            <div className="absolute inset-1/4" data-node-id="I231:2684;131:915" data-name="Group">
              <div className="absolute inset-[-8%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup9} />
              </div>
            </div>
          </div>
        </a>
        <div className="absolute content-stretch flex flex-col gap-[12px] items-start left-[16px] top-[84px] w-[361px]" data-node-id="231:2691" data-name="Content">
          <div className="backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[52px] overflow-clip relative rounded-[26px] shadow-[0px_8px_24px_0px_#14141f1f] shrink-0 w-full" data-node-id="231:2692" data-name="Search">
            <div className="absolute left-[17px] overflow-clip size-[20px] top-[15px]" data-node-id="231:2693" data-name="Icon/search">
              <div className="absolute inset-[20%_17.5%_17.5%_20%]" data-node-id="231:2694" data-name="Group">
                <div className="absolute inset-[-6.4%]">
                  <img alt="" className="block max-w-none size-full" src={imgGroup10} />
                </div>
              </div>
            </div>
            <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[47px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[16px] whitespace-nowrap" data-node-id="231:2697">
              Search exercises
            </p>
          </div>
          <div className="bg-[var(--hairline,#e4e4e8)] h-[12px] relative rounded-[6px] shrink-0 w-[64px]" data-node-id="231:2698" data-name="Skeleton" />
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col items-start overflow-clip relative rounded-[24px] shrink-0 w-full" data-node-id="231:2699" data-name="Loading rows">
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[12px] relative shrink-0 w-full" data-node-id="231:2700" data-name="Skeleton row">
              <div className="bg-[var(--hairline,#e4e4e8)] relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:2701" data-name="Skeleton" />
              <div className="content-stretch flex flex-[1_0_0] flex-col gap-[8px] items-start min-w-px relative" data-node-id="231:2702" data-name="Bars">
                <div className="bg-[var(--hairline,#e4e4e8)] h-[12px] relative rounded-[6px] shrink-0 w-[150px]" data-node-id="231:2703" data-name="Skeleton" />
                <div className="bg-[var(--hairline,#e4e4e8)] h-[10px] relative rounded-[5px] shrink-0 w-[60px]" data-node-id="231:2704" data-name="Skeleton" />
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="231:2705" data-name="Hairline" />
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[12px] relative shrink-0 w-full" data-node-id="231:2706" data-name="Skeleton row">
              <div className="bg-[var(--hairline,#e4e4e8)] relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:2707" data-name="Skeleton" />
              <div className="content-stretch flex flex-[1_0_0] flex-col gap-[8px] items-start min-w-px relative" data-node-id="231:2708" data-name="Bars">
                <div className="bg-[var(--hairline,#e4e4e8)] h-[12px] relative rounded-[6px] shrink-0 w-[120px]" data-node-id="231:2709" data-name="Skeleton" />
                <div className="bg-[var(--hairline,#e4e4e8)] h-[10px] relative rounded-[5px] shrink-0 w-[60px]" data-node-id="231:2710" data-name="Skeleton" />
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="231:2711" data-name="Hairline" />
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[12px] relative shrink-0 w-full" data-node-id="231:2712" data-name="Skeleton row">
              <div className="bg-[var(--hairline,#e4e4e8)] relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:2713" data-name="Skeleton" />
              <div className="content-stretch flex flex-[1_0_0] flex-col gap-[8px] items-start min-w-px relative" data-node-id="231:2714" data-name="Bars">
                <div className="bg-[var(--hairline,#e4e4e8)] h-[12px] relative rounded-[6px] shrink-0 w-[170px]" data-node-id="231:2715" data-name="Skeleton" />
                <div className="bg-[var(--hairline,#e4e4e8)] h-[10px] relative rounded-[5px] shrink-0 w-[60px]" data-node-id="231:2716" data-name="Skeleton" />
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="231:2717" data-name="Hairline" />
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[12px] relative shrink-0 w-full" data-node-id="231:2718" data-name="Skeleton row">
              <div className="bg-[var(--hairline,#e4e4e8)] relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:2719" data-name="Skeleton" />
              <div className="content-stretch flex flex-[1_0_0] flex-col gap-[8px] items-start min-w-px relative" data-node-id="231:2720" data-name="Bars">
                <div className="bg-[var(--hairline,#e4e4e8)] h-[12px] relative rounded-[6px] shrink-0 w-[110px]" data-node-id="231:2721" data-name="Skeleton" />
                <div className="bg-[var(--hairline,#e4e4e8)] h-[10px] relative rounded-[5px] shrink-0 w-[60px]" data-node-id="231:2722" data-name="Skeleton" />
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="231:2723" data-name="Hairline" />
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[12px] relative shrink-0 w-full" data-node-id="231:2724" data-name="Skeleton row">
              <div className="bg-[var(--hairline,#e4e4e8)] relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:2725" data-name="Skeleton" />
              <div className="content-stretch flex flex-[1_0_0] flex-col gap-[8px] items-start min-w-px relative" data-node-id="231:2726" data-name="Bars">
                <div className="bg-[var(--hairline,#e4e4e8)] h-[12px] relative rounded-[6px] shrink-0 w-[140px]" data-node-id="231:2727" data-name="Skeleton" />
                <div className="bg-[var(--hairline,#e4e4e8)] h-[10px] relative rounded-[5px] shrink-0 w-[60px]" data-node-id="231:2728" data-name="Skeleton" />
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="231:2729" data-name="Hairline" />
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[12px] relative shrink-0 w-full" data-node-id="231:2730" data-name="Skeleton row">
              <div className="bg-[var(--hairline,#e4e4e8)] relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:2731" data-name="Skeleton" />
              <div className="content-stretch flex flex-[1_0_0] flex-col gap-[8px] items-start min-w-px relative" data-node-id="231:2732" data-name="Bars">
                <div className="bg-[var(--hairline,#e4e4e8)] h-[12px] relative rounded-[6px] shrink-0 w-[130px]" data-node-id="231:2733" data-name="Skeleton" />
                <div className="bg-[var(--hairline,#e4e4e8)] h-[10px] relative rounded-[5px] shrink-0 w-[60px]" data-node-id="231:2734" data-name="Skeleton" />
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
