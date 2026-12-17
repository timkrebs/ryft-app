const assetPathPrefix = "https://www.figma.com/api/mcp/asset/d80e3bb1-6572-4c07-acac-26e449c09865";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/ba4f0f73069a6f5a.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/b05bb79e18a5769c.svg`;
const imgGroup2 = `${assetPathPrefix}/2fbb60308ce1b305.svg`;
const imgGroup3 = `${assetPathPrefix}/6e3efdb5c701e02d.svg`;
const imgGroup4 = `${assetPathPrefix}/5caa96ecd78f3fc2.svg`;
const imgGroup5 = `${assetPathPrefix}/8cc0c1051a35f730.svg`;
const imgGroup6 = `${assetPathPrefix}/65432caf2283bd3a.svg`;
const imgGroup7 = `${assetPathPrefix}/76192abce4cbd045.svg`;
const imgGroup8 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;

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

export default function WorkoutNotSyncedOffline() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="232:2953" data-name="Workout · Not synced · Offline">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="232:2954" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="232:2955">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="232:2956" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="232:2957" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <a className="absolute backdrop-blur-[12px] bg-[#ffffffb8] block border border-[#ffffffe6] border-solid cursor-pointer left-[16px] overflow-clip rounded-[20px] shadow-[0px_8px_24px_0px_#14141f1f] size-[40px] top-[54px]" data-node-id="232:2963" data-name="Minimise">
        <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="232:2964" data-name="Icon/down">
          <div className="absolute bottom-[35%] left-1/4 right-1/4 top-[40%]" data-node-id="232:2965" data-name="Group">
            <div className="absolute inset-[-16%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </a>
      <CircleButton className="absolute block cursor-pointer left-[337px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="232:2968">
        Strength · Upper Body
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[52px] text-[color:var(--carbon,#151515)] text-center top-[106px] tracking-[-1.56px] whitespace-nowrap" data-node-id="232:2969">
        24:18
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[170px] whitespace-nowrap" data-node-id="232:2970">
        Duration
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[204px] w-[178px]" data-node-id="232:2971" data-name="Heart rate">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="232:2972" data-name="Icon/heart">
          <div className="absolute inset-[22.9%_17.46%_17.5%_17.46%]" data-node-id="232:2973" data-name="Group">
            <div className="absolute inset-[-6.71%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="232:2975">
          Heart rate
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="232:2976">
          132
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[49px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="232:2977">
          bpm
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[201px] overflow-clip rounded-[24px] top-[204px] w-[178px]" data-node-id="232:2978" data-name="Volume">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="232:2979" data-name="Icon/dumbbell">
          <div className="absolute inset-[30%_15%]" data-node-id="232:2980" data-name="Group">
            <div className="absolute inset-[-10%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="232:2982">
          Volume
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="232:2983">
          2,840
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[69px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="232:2984">
          kg
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[330px] left-[14px] overflow-clip rounded-[24px] top-[290px] w-[365px]" data-node-id="232:2985" data-name="Exercise">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[16px] whitespace-nowrap" data-node-id="232:2986">
          Bench press
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[42px] whitespace-nowrap" data-node-id="232:2987">
          Exercise 2 of 5 · last time 60 kg × 8
        </p>
        <div className="absolute left-[331px] overflow-clip size-[20px] top-[18px]" data-node-id="232:2988" data-name="Icon/more">
          <div className="absolute inset-[47%_22%]" data-node-id="232:2989" data-name="Group">
            <div className="absolute inset-[-66.67%_-7.14%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[72px] whitespace-nowrap" data-node-id="232:2993">
          Set
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[126.5px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[72px] whitespace-nowrap" data-node-id="232:2994">
          kg
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[226.5px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[72px] whitespace-nowrap" data-node-id="232:2995">
          Reps
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[100px]" data-node-id="232:2996" data-name="Set 1">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="232:2997">
            1
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[98px] w-[84px]" data-node-id="232:2998" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="232:2999">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[98px] w-[84px]" data-node-id="232:3000" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="232:3001">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--carbon,#151515)] left-[301px] overflow-clip rounded-[20px] size-[40px] top-[96px]" data-node-id="232:3002" data-name="Check">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="232:3003" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="232:3004" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[148px]" data-node-id="232:3006" data-name="Set 2">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="232:3007">
            2
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[36px] left-[84px] overflow-clip rounded-[12px] top-[146px] w-[84px]" data-node-id="232:3008" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[40.5px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[7.5px] whitespace-nowrap" data-node-id="232:3009">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[36px] left-[184px] overflow-clip rounded-[12px] top-[146px] w-[84px]" data-node-id="232:3010" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[40.5px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[7.5px] whitespace-nowrap" data-node-id="232:3011">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--volt,#d1fa38)] left-[301px] overflow-clip rounded-[20px] size-[40px] top-[144px]" data-node-id="232:3012" data-name="Check">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="232:3013" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="232:3014" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[196px]" data-node-id="232:3016" data-name="Set 3">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="232:3017">
            3
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[194px] w-[84px]" data-node-id="232:3018" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="232:3019">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[194px] w-[84px]" data-node-id="232:3020" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="232:3021">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--hairline,#e4e4e8)] border-solid left-[301px] rounded-[20px] size-[40px] top-[192px]" data-node-id="232:3022" data-name="Check" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[244px]" data-node-id="232:3023" data-name="Set 4">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="232:3024">
            4
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[242px] w-[84px]" data-node-id="232:3025" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="232:3026">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[242px] w-[84px]" data-node-id="232:3027" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="232:3028">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--hairline,#e4e4e8)] border-solid left-[301px] rounded-[20px] size-[40px] top-[240px]" data-node-id="232:3029" data-name="Check" />
        <div className="absolute content-stretch flex gap-[6px] items-center left-[18px] top-[292px]" data-node-id="232:3030" data-name="Add set">
          <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="232:3031" data-name="Icon/plus">
            <div className="absolute inset-[20%]" data-node-id="232:3032" data-name="Group">
              <div className="absolute inset-[-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup6} />
              </div>
            </div>
          </div>
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="232:3034">
            Add set
          </p>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[60px] left-[14px] overflow-clip rounded-[20px] top-[630px] w-[365px]" data-node-id="232:3035" data-name="Next exercise">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[14px]" data-node-id="232:3036" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="232:3037" data-name="Icon/dumbbell">
            <div className="absolute inset-[30%_15%]" data-node-id="232:3038" data-name="Group">
              <div className="absolute inset-[-10%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup7} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="232:3040">
          Overhead press
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="232:3041">
          Next · 3 sets
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[22px]" data-node-id="232:3042" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="232:3043" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup8} />
            </div>
          </div>
        </div>
      </div>
      <a className="absolute bg-[var(--pure,white)] block border border-[var(--hairline,#e4e4e8)] border-solid cursor-pointer h-[56px] left-[16px] overflow-clip rounded-[28px] top-[714px] w-[172px]" data-node-id="232:3045" data-name="Rest button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[85px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[18px] w-[172px]" data-node-id="232:3046">
          Rest timer
        </p>
      </a>
      <a className="absolute bg-[var(--volt,#d1fa38)] block cursor-pointer h-[56px] left-[205px] overflow-clip rounded-[28px] top-[714px] w-[172px]" data-node-id="232:3047" data-name="Finish button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[86px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[172px]" data-node-id="232:3048">
          Finish
        </p>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="232:3049" data-name="Home indicator" />
      <div className="absolute content-stretch flex flex-col items-start left-[16px] top-[86px] w-[361px]" data-node-id="232:3057" data-name="Offline line">
        <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[normal] not-italic relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] text-center w-full" data-node-id="232:3058">
          Offline. Your sets are saved on this iPhone.
        </p>
      </div>
    </div>
  );
}
