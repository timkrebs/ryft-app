const assetPathPrefix = "https://www.figma.com/api/mcp/asset/b155fa0c-fc06-4635-a553-9910c1edd573";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/ba4f0f73069a6f5a.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/b05bb79e18a5769c.svg`;
const imgGroup2 = `${assetPathPrefix}/822bea501933041e.svg`;
const imgGroup3 = `${assetPathPrefix}/8ab359fe69afbbe5.svg`;
const imgDot = `${assetPathPrefix}/778125a9e32f78b5.svg`;
const imgTrend = `${assetPathPrefix}/c1b18b9393d7917b.svg`;
const imgGroup4 = `${assetPathPrefix}/2ebf9737664b0668.svg`;
const imgGroup5 = `${assetPathPrefix}/244ea616dd3c83cf.svg`;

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

export default function WorkoutTimedActivityPaused() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="248:3035" data-name="Workout · Timed activity · Paused">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="248:3036" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="248:3037">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="248:3038" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="248:3039" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid left-[16px] overflow-clip rounded-[20px] shadow-[0px_8px_24px_0px_#14141f1f] size-[40px] top-[54px]" data-node-id="248:3045" data-name="Minimise">
        <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="248:3046" data-name="Icon/down">
          <div className="absolute bottom-[35%] left-1/4 right-1/4 top-[40%]" data-node-id="248:3047" data-name="Group">
            <div className="absolute inset-[-16%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </div>
      <CircleButton className="absolute left-[337px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="248:3050">
        Outdoor run
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[196.5px] not-italic opacity-40 text-[52px] text-[color:var(--carbon,#151515)] text-center top-[106px] tracking-[-1.56px] whitespace-nowrap" data-node-id="248:3051">
        32:10
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[197px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[170px] whitespace-nowrap" data-node-id="248:3052">
        Paused
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[204px] w-[178px]" data-node-id="248:3053" data-name="Distance">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="248:3054" data-name="Icon/run">
          <div className="absolute inset-[12.5%_17.5%_10%_22.5%]" data-node-id="248:3055" data-name="Group">
            <div className="absolute inset-[-5.16%_-6.67%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="248:3058">
          Distance
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="248:3059">
          5.02
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[56px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="248:3060">
          km
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[201px] overflow-clip rounded-[24px] top-[204px] w-[178px]" data-node-id="248:3061" data-name="Pace">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="248:3062" data-name="Icon/gauge">
          <div className="absolute inset-[16.97%_15%_30%_15%]" data-node-id="248:3063" data-name="Group">
            <div className="absolute inset-[-7.54%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="248:3066">
          Pace
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="248:3067">
          6:24
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[57px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="248:3068">
          /km
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[196px] left-[14px] overflow-clip rounded-[24px] top-[290px] w-[365px]" data-node-id="248:3069" data-name="Heart rate card">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="248:3070">
          Heart rate
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] content-stretch flex gap-[6px] h-[24px] items-center left-[276px] overflow-clip px-[10px] rounded-[12px] top-[12px]" data-node-id="248:3071" data-name="Pill Zone 3">
          <div className="relative shrink-0 size-[6px]" data-node-id="248:3072" data-name="Dot">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot} />
          </div>
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[12px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="248:3073">
            Zone 3
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[44px] text-[color:var(--carbon,#151515)] top-[38px] tracking-[-1.32px] whitespace-nowrap" data-node-id="248:3074">
          148
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[98px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="248:3075">
          bpm
        </p>
        <div className="absolute h-[48px] left-[160px] top-[44px] w-[187px]" data-node-id="248:3076" data-name="Trend">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgTrend} />
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[18px] rounded-[5px] top-[116px] w-[61px]" data-node-id="248:3080" data-name="Zone 1" />
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[48.5px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-center top-[132px] whitespace-nowrap" data-node-id="248:3081">
          1
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[85px] rounded-[5px] top-[116px] w-[61px]" data-node-id="248:3082" data-name="Zone 2" />
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[115.5px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-center top-[132px] whitespace-nowrap" data-node-id="248:3083">
          2
        </p>
        <div className="absolute bg-[var(--strain,#ff6334)] h-[10px] left-[152px] rounded-[5px] top-[116px] w-[61px]" data-node-id="248:3084" data-name="Zone 3" />
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[182.5px] not-italic text-[10px] text-[color:var(--carbon,#151515)] text-center top-[132px] whitespace-nowrap" data-node-id="248:3085">
          3
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[219px] rounded-[5px] top-[116px] w-[61px]" data-node-id="248:3086" data-name="Zone 4" />
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[249.5px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-center top-[132px] whitespace-nowrap" data-node-id="248:3087">
          4
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[286px] rounded-[5px] top-[116px] w-[61px]" data-node-id="248:3088" data-name="Zone 5" />
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[316.5px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-center top-[132px] whitespace-nowrap" data-node-id="248:3089">
          5
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[162px] whitespace-nowrap" data-node-id="248:3090">
          12 min in zone 3
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[496px] w-[178px]" data-node-id="248:3091" data-name="Active energy">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="248:3092" data-name="Icon/flame">
          <div className="absolute bottom-[12.5%] left-1/4 right-1/4 top-[20%]" data-node-id="248:3093" data-name="Group">
            <div className="absolute inset-[-5.93%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup4} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="248:3095">
          Active energy
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="248:3096">
          312
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[49px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="248:3097">
          kcal
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[201px] overflow-clip rounded-[24px] top-[496px] w-[178px]" data-node-id="248:3098" data-name="Steps">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="248:3099" data-name="Icon/walk">
          <div className="absolute bottom-[10%] left-[32.5%] right-1/4 top-[12.5%]" data-node-id="248:3100" data-name="Group">
            <div className="absolute inset-[-5.16%_-9.41%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup5} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="248:3103">
          Steps
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="248:3104">
          4,180
        </p>
      </div>
      <a className="absolute bg-[var(--pure,white)] block border border-[var(--hairline,#e4e4e8)] border-solid cursor-pointer h-[56px] left-[16px] overflow-clip rounded-[28px] top-[714px] w-[172px]" data-node-id="248:3105" data-name="Resume button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[85px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[18px] w-[172px]" data-node-id="248:3106">
          Resume
        </p>
      </a>
      <a className="absolute bg-[var(--volt,#d1fa38)] block cursor-pointer h-[56px] left-[205px] overflow-clip rounded-[28px] top-[714px] w-[172px]" data-node-id="248:3107" data-name="Finish button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[86px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[172px]" data-node-id="248:3108">
          Finish
        </p>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="248:3109" data-name="Home indicator" />
    </div>
  );
}
