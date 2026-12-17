const assetPathPrefix = "https://www.figma.com/api/mcp/asset/69254940-a463-441c-ad99-ae21a518c68e";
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
const imgGroup11 = `${assetPathPrefix}/b78354ffb76a4454.svg`;
const imgGroup12 = `${assetPathPrefix}/3d5339e4fc9fccc3.svg`;
const imgGroup13 = `${assetPathPrefix}/a5f7e834e1252525.svg`;
const imgGroup14 = `${assetPathPrefix}/b97307802229351b.svg`;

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

export default function WorkoutAddExerciseOffline() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="231:2875" data-name="Workout · Add exercise · Offline">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="231:2876" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <a className="absolute backdrop-blur-[12px] bg-[#ffffffb8] block border border-[#ffffffe6] border-solid cursor-pointer left-[16px] overflow-clip rounded-[20px] shadow-[0px_8px_24px_0px_#14141f1f] size-[40px] top-[54px]" data-node-id="231:2885" data-name="Minimise">
        <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="231:2886" data-name="Icon/down">
          <div className="absolute bottom-[35%] left-1/4 right-1/4 top-[40%]" data-node-id="231:2887" data-name="Group">
            <div className="absolute inset-[-16%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </a>
      <CircleButton className="absolute block cursor-pointer left-[337px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="231:2890">
        Strength · Upper Body
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[52px] text-[color:var(--carbon,#151515)] text-center top-[106px] tracking-[-1.56px] whitespace-nowrap" data-node-id="231:2891">
        24:18
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[170px] whitespace-nowrap" data-node-id="231:2892">
        Duration
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[204px] w-[178px]" data-node-id="231:2893" data-name="Heart rate">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="231:2894" data-name="Icon/heart">
          <div className="absolute inset-[22.9%_17.46%_17.5%_17.46%]" data-node-id="231:2895" data-name="Group">
            <div className="absolute inset-[-6.71%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="231:2897">
          Heart rate
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="231:2898">
          132
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[49px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="231:2899">
          bpm
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[201px] overflow-clip rounded-[24px] top-[204px] w-[178px]" data-node-id="231:2900" data-name="Volume">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="231:2901" data-name="Icon/dumbbell">
          <div className="absolute inset-[30%_15%]" data-node-id="231:2902" data-name="Group">
            <div className="absolute inset-[-10%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="231:2904">
          Volume
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="231:2905">
          2,840
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[69px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="231:2906">
          kg
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[330px] left-[14px] overflow-clip rounded-[24px] top-[290px] w-[365px]" data-node-id="231:2907" data-name="Exercise">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[16px] whitespace-nowrap" data-node-id="231:2908">
          Bench press
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[42px] whitespace-nowrap" data-node-id="231:2909">
          Exercise 2 of 5 · last time 60 kg × 8
        </p>
        <div className="absolute left-[331px] overflow-clip size-[20px] top-[18px]" data-node-id="231:2910" data-name="Icon/more">
          <div className="absolute inset-[47%_22%]" data-node-id="231:2911" data-name="Group">
            <div className="absolute inset-[-66.67%_-7.14%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[72px] whitespace-nowrap" data-node-id="231:2915">
          Set
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[126.5px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[72px] whitespace-nowrap" data-node-id="231:2916">
          kg
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[226.5px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[72px] whitespace-nowrap" data-node-id="231:2917">
          Reps
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[100px]" data-node-id="231:2918" data-name="Set 1">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="231:2919">
            1
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[98px] w-[84px]" data-node-id="231:2920" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2921">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[98px] w-[84px]" data-node-id="231:2922" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2923">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--carbon,#151515)] left-[301px] overflow-clip rounded-[20px] size-[40px] top-[96px]" data-node-id="231:2924" data-name="Check">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="231:2925" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="231:2926" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[148px]" data-node-id="231:2928" data-name="Set 2">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="231:2929">
            2
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[36px] left-[84px] overflow-clip rounded-[12px] top-[146px] w-[84px]" data-node-id="231:2930" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[40.5px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[7.5px] whitespace-nowrap" data-node-id="231:2931">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[36px] left-[184px] overflow-clip rounded-[12px] top-[146px] w-[84px]" data-node-id="231:2932" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[40.5px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[7.5px] whitespace-nowrap" data-node-id="231:2933">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--volt,#d1fa38)] left-[301px] overflow-clip rounded-[20px] size-[40px] top-[144px]" data-node-id="231:2934" data-name="Check">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="231:2935" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="231:2936" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[196px]" data-node-id="231:2938" data-name="Set 3">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="231:2939">
            3
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[194px] w-[84px]" data-node-id="231:2940" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2941">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[194px] w-[84px]" data-node-id="231:2942" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2943">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--hairline,#e4e4e8)] border-solid left-[301px] rounded-[20px] size-[40px] top-[192px]" data-node-id="231:2944" data-name="Check" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[244px]" data-node-id="231:2945" data-name="Set 4">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="231:2946">
            4
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[242px] w-[84px]" data-node-id="231:2947" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2948">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[242px] w-[84px]" data-node-id="231:2949" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="231:2950">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--hairline,#e4e4e8)] border-solid left-[301px] rounded-[20px] size-[40px] top-[240px]" data-node-id="231:2951" data-name="Check" />
        <div className="absolute content-stretch flex gap-[6px] items-center left-[18px] top-[292px]" data-node-id="231:2952" data-name="Add set">
          <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="231:2953" data-name="Icon/plus">
            <div className="absolute inset-[20%]" data-node-id="231:2954" data-name="Group">
              <div className="absolute inset-[-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup6} />
              </div>
            </div>
          </div>
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="231:2956">
            Add set
          </p>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[60px] left-[14px] overflow-clip rounded-[20px] top-[630px] w-[365px]" data-node-id="231:2957" data-name="Next exercise">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[14px]" data-node-id="231:2958" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="231:2959" data-name="Icon/dumbbell">
            <div className="absolute inset-[30%_15%]" data-node-id="231:2960" data-name="Group">
              <div className="absolute inset-[-10%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup7} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="231:2962">
          Overhead press
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="231:2963">
          Next · 3 sets
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[22px]" data-node-id="231:2964" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="231:2965" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup8} />
            </div>
          </div>
        </div>
      </div>
      <a className="absolute bg-[var(--pure,white)] block border border-[var(--hairline,#e4e4e8)] border-solid cursor-pointer h-[56px] left-[16px] overflow-clip rounded-[28px] top-[714px] w-[172px]" data-node-id="231:2967" data-name="Rest button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[85px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[18px] w-[172px]" data-node-id="231:2968">
          Rest timer
        </p>
      </a>
      <a className="absolute bg-[var(--volt,#d1fa38)] block cursor-pointer h-[56px] left-[205px] overflow-clip rounded-[28px] top-[714px] w-[172px]" data-node-id="231:2969" data-name="Finish button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[86px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[172px]" data-node-id="231:2970">
          Finish
        </p>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="231:2971" data-name="Home indicator" />
      <a className="absolute bg-[#1515155c] block cursor-pointer h-[852px] left-0 top-0 w-[393px]" data-node-id="231:2979" data-name="Dim" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="231:2877">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="231:2878" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="231:2879" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute backdrop-blur-[15px] bg-[#f2f2f4f0] h-[708px] left-0 overflow-clip rounded-tl-[34px] rounded-tr-[34px] shadow-[0px_-10px_36px_0px_#14141f29] top-[144px] w-[393px]" data-node-id="231:2980" data-name="Add exercise sheet">
        <a className="absolute block cursor-pointer h-[76px] left-0 top-0 w-[393px]" data-node-id="231:2982" data-name="Sheet header">
          <div className="absolute bg-[#1515152e] h-[5px] left-[178.5px] rounded-[2.5px] top-[8px] w-[36px]" data-node-id="I231:2982;131:911" data-name="Grabber" />
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[24px] text-[color:var(--carbon,#151515)] text-left top-[28px] tracking-[-0.36px] whitespace-nowrap" data-node-id="I231:2982;131:912">
            Add exercise
          </p>
          <div className="absolute left-[335px] size-[36px] top-[28px]" data-node-id="I231:2982;131:913" data-name="Close">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgClose} />
          </div>
          <div className="absolute left-[343px] overflow-clip size-[20px] top-[36px]" data-node-id="I231:2982;131:914" data-name="Icon/x">
            <div className="absolute inset-1/4" data-node-id="I231:2982;131:915" data-name="Group">
              <div className="absolute inset-[-8%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup9} />
              </div>
            </div>
          </div>
        </a>
        <div className="absolute content-stretch flex flex-col gap-[12px] items-start left-[16px] top-[84px] w-[361px]" data-node-id="231:2989" data-name="Content">
          <div className="backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[52px] overflow-clip relative rounded-[26px] shadow-[0px_8px_24px_0px_#14141f1f] shrink-0 w-full" data-node-id="231:2990" data-name="Search">
            <div className="absolute left-[17px] overflow-clip size-[20px] top-[15px]" data-node-id="231:2991" data-name="Icon/search">
              <div className="absolute inset-[20%_17.5%_17.5%_20%]" data-node-id="231:2992" data-name="Group">
                <div className="absolute inset-[-6.4%]">
                  <img alt="" className="block max-w-none size-full" src={imgGroup10} />
                </div>
              </div>
            </div>
            <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[47px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[16px] whitespace-nowrap" data-node-id="231:2995">
              Search exercises
            </p>
          </div>
          <div className="content-stretch flex gap-[8px] items-center relative shrink-0 w-full" data-node-id="231:2996" data-name="Offline line">
            <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="231:2997" data-name="Icon/info">
              <div className="absolute inset-[15%]" data-node-id="231:2998" data-name="Group">
                <div className="absolute inset-[-5.71%]">
                  <img alt="" className="block max-w-none size-full" src={imgGroup11} />
                </div>
              </div>
            </div>
            <p className="[word-break:break-word] flex-[1_0_0] font-['Inter:Regular'] font-normal leading-[normal] min-w-px not-italic relative text-[13px] text-[color:var(--muted,#6c6c73)]" data-node-id="231:3001">
              Offline. Showing your saved exercise library.
            </p>
          </div>
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="231:3002">
            Recent
          </p>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col items-start overflow-clip relative rounded-[24px] shrink-0 w-full" data-node-id="231:3003" data-name="Recent">
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="231:3004" data-name="Exercise row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:3005" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="231:3006" data-name="Icon/dumbbell">
                  <div className="absolute inset-[30%_15%]" data-node-id="231:3007" data-name="Group">
                    <div className="absolute inset-[-10%_-5.71%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup7} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="231:3009" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="231:3010">
                  Bench press
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="231:3011">
                  Chest
                </p>
              </div>
              <div className="bg-[var(--carbon,#151515)] overflow-clip relative rounded-[14px] shrink-0 size-[28px]" data-node-id="231:3012" data-name="Mark added">
                <div className="absolute left-[5px] overflow-clip size-[18px] top-[5px]" data-node-id="231:3013" data-name="Icon/check">
                  <div className="absolute inset-[27.5%_20%]" data-node-id="231:3014" data-name="Group">
                    <div className="absolute inset-[-8.89%_-6.67%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup12} />
                    </div>
                  </div>
                </div>
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="231:3016" data-name="Hairline" />
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="231:3017" data-name="Exercise row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:3018" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="231:3019" data-name="Icon/dumbbell">
                  <div className="absolute inset-[30%_15%]" data-node-id="231:3020" data-name="Group">
                    <div className="absolute inset-[-10%_-5.71%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup7} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="231:3022" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="231:3023">
                  Overhead press
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="231:3024">
                  Shoulders
                </p>
              </div>
              <div className="bg-[var(--carbon,#151515)] overflow-clip relative rounded-[14px] shrink-0 size-[28px]" data-node-id="231:3025" data-name="Mark added">
                <div className="absolute left-[5px] overflow-clip size-[18px] top-[5px]" data-node-id="231:3026" data-name="Icon/check">
                  <div className="absolute inset-[27.5%_20%]" data-node-id="231:3027" data-name="Group">
                    <div className="absolute inset-[-8.89%_-6.67%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup12} />
                    </div>
                  </div>
                </div>
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="231:3029" data-name="Hairline" />
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="231:3030" data-name="Exercise row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:3031" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="231:3032" data-name="Icon/dumbbell">
                  <div className="absolute inset-[30%_15%]" data-node-id="231:3033" data-name="Group">
                    <div className="absolute inset-[-10%_-5.71%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup7} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="231:3035" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="231:3036">
                  Barbell row
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="231:3037">
                  Upper back
                </p>
              </div>
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[14px] shrink-0 size-[28px]" data-node-id="231:3038" data-name="Mark add">
                <div className="absolute left-[5px] overflow-clip size-[18px] top-[5px]" data-node-id="231:3039" data-name="Icon/plus">
                  <div className="absolute inset-[20%]" data-node-id="231:3040" data-name="Group">
                    <div className="absolute inset-[-6.67%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup13} />
                    </div>
                  </div>
                </div>
              </div>
            </div>
          </div>
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="231:3042">
            All exercises
          </p>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col items-start overflow-clip relative rounded-[24px] shrink-0 w-full" data-node-id="231:3043" data-name="All exercises">
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="231:3044" data-name="Exercise row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:3045" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="231:3046" data-name="Icon/dumbbell">
                  <div className="absolute inset-[30%_15%]" data-node-id="231:3047" data-name="Group">
                    <div className="absolute inset-[-10%_-5.71%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup7} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="231:3049" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="231:3050">
                  Back squat
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="231:3051">
                  Legs
                </p>
              </div>
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[14px] shrink-0 size-[28px]" data-node-id="231:3052" data-name="Mark add">
                <div className="absolute left-[5px] overflow-clip size-[18px] top-[5px]" data-node-id="231:3053" data-name="Icon/plus">
                  <div className="absolute inset-[20%]" data-node-id="231:3054" data-name="Group">
                    <div className="absolute inset-[-6.67%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup13} />
                    </div>
                  </div>
                </div>
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="231:3056" data-name="Hairline" />
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="231:3057" data-name="Exercise row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:3058" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="231:3059" data-name="Icon/dumbbell">
                  <div className="absolute inset-[30%_15%]" data-node-id="231:3060" data-name="Group">
                    <div className="absolute inset-[-10%_-5.71%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup7} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="231:3062" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="231:3063">
                  Biceps curl
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="231:3064">
                  Arms
                </p>
              </div>
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[14px] shrink-0 size-[28px]" data-node-id="231:3065" data-name="Mark add">
                <div className="absolute left-[5px] overflow-clip size-[18px] top-[5px]" data-node-id="231:3066" data-name="Icon/plus">
                  <div className="absolute inset-[20%]" data-node-id="231:3067" data-name="Group">
                    <div className="absolute inset-[-6.67%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup13} />
                    </div>
                  </div>
                </div>
              </div>
            </div>
          </div>
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col items-start overflow-clip relative rounded-[24px] shrink-0 w-full" data-node-id="231:3069" data-name="Custom">
            <a className="content-stretch cursor-pointer flex gap-[12px] items-center px-[16px] py-[15px] relative shrink-0 w-full" data-node-id="231:3070" data-name="List row">
              <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[10px] shrink-0 size-[32px]" data-node-id="231:3071" data-name="Icon tile">
                <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="231:3072" data-name="Icon/plus">
                  <div className="absolute inset-[20%]" data-node-id="231:3073" data-name="Group">
                    <div className="absolute inset-[-6.67%]">
                      <img alt="" className="block max-w-none size-full" src={imgGroup13} />
                    </div>
                  </div>
                </div>
              </div>
              <div className="content-stretch flex flex-[1_0_0] flex-col items-start min-w-px relative" data-node-id="231:3075" data-name="Text">
                <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] text-left w-full" data-node-id="231:3076">
                  Custom exercise
                </p>
              </div>
              <div className="overflow-clip relative shrink-0 size-[18px]" data-node-id="231:3077" data-name="Icon/right">
                <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="231:3078" data-name="Group">
                  <div className="absolute inset-[-6.67%_-13.33%]">
                    <img alt="" className="block max-w-none size-full" src={imgGroup14} />
                  </div>
                </div>
              </div>
            </a>
          </div>
          <a className="bg-[var(--volt,#d1fa38)] content-stretch cursor-pointer flex h-[56px] items-center justify-center overflow-clip relative rounded-[28px] shrink-0 w-full" data-node-id="231:3080" data-name="Button/Primary">
            <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[16px] text-[color:var(--carbon,#151515)] text-left whitespace-nowrap" data-node-id="231:3081">
              Add 2 exercises
            </p>
          </a>
        </div>
      </div>
    </div>
  );
}
