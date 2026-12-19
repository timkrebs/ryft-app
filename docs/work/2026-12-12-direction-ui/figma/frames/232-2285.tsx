const assetPathPrefix = "https://www.figma.com/api/mcp/asset/8ff9199d-360e-4722-b85b-2c1d9e6825d5";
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

export default function WorkoutReorder() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="232:2285" data-name="Workout · Reorder">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="232:2286" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <a className="absolute backdrop-blur-[12px] bg-[#ffffffb8] block border border-[#ffffffe6] border-solid cursor-pointer left-[16px] overflow-clip rounded-[20px] shadow-[0px_8px_24px_0px_#14141f1f] size-[40px] top-[54px]" data-node-id="232:2295" data-name="Minimise">
        <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="232:2296" data-name="Icon/down">
          <div className="absolute bottom-[35%] left-1/4 right-1/4 top-[40%]" data-node-id="232:2297" data-name="Group">
            <div className="absolute inset-[-16%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </a>
      <CircleButton className="absolute block cursor-pointer left-[337px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="232:2300">
        Strength · Upper Body
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[52px] text-[color:var(--carbon,#151515)] text-center top-[106px] tracking-[-1.56px] whitespace-nowrap" data-node-id="232:2301">
        24:18
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[170px] whitespace-nowrap" data-node-id="232:2302">
        Duration
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[204px] w-[178px]" data-node-id="232:2303" data-name="Heart rate">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="232:2304" data-name="Icon/heart">
          <div className="absolute inset-[22.9%_17.46%_17.5%_17.46%]" data-node-id="232:2305" data-name="Group">
            <div className="absolute inset-[-6.71%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="232:2307">
          Heart rate
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="232:2308">
          132
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[49px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="232:2309">
          bpm
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[201px] overflow-clip rounded-[24px] top-[204px] w-[178px]" data-node-id="232:2310" data-name="Volume">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="232:2311" data-name="Icon/dumbbell">
          <div className="absolute inset-[30%_15%]" data-node-id="232:2312" data-name="Group">
            <div className="absolute inset-[-10%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="232:2314">
          Volume
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="232:2315">
          2,840
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[69px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="232:2316">
          kg
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[330px] left-[14px] overflow-clip rounded-[24px] top-[290px] w-[365px]" data-node-id="232:2317" data-name="Exercise">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[16px] whitespace-nowrap" data-node-id="232:2318">
          Bench press
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[42px] whitespace-nowrap" data-node-id="232:2319">
          Exercise 2 of 5 · last time 60 kg × 8
        </p>
        <div className="absolute left-[331px] overflow-clip size-[20px] top-[18px]" data-node-id="232:2320" data-name="Icon/more">
          <div className="absolute inset-[47%_22%]" data-node-id="232:2321" data-name="Group">
            <div className="absolute inset-[-66.67%_-7.14%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[72px] whitespace-nowrap" data-node-id="232:2325">
          Set
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[126.5px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[72px] whitespace-nowrap" data-node-id="232:2326">
          kg
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[226.5px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[72px] whitespace-nowrap" data-node-id="232:2327">
          Reps
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[100px]" data-node-id="232:2328" data-name="Set 1">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="232:2329">
            1
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[98px] w-[84px]" data-node-id="232:2330" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="232:2331">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[98px] w-[84px]" data-node-id="232:2332" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="232:2333">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--carbon,#151515)] left-[301px] overflow-clip rounded-[20px] size-[40px] top-[96px]" data-node-id="232:2334" data-name="Check">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="232:2335" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="232:2336" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[148px]" data-node-id="232:2338" data-name="Set 2">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="232:2339">
            2
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[36px] left-[84px] overflow-clip rounded-[12px] top-[146px] w-[84px]" data-node-id="232:2340" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[40.5px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[7.5px] whitespace-nowrap" data-node-id="232:2341">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[36px] left-[184px] overflow-clip rounded-[12px] top-[146px] w-[84px]" data-node-id="232:2342" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[40.5px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[7.5px] whitespace-nowrap" data-node-id="232:2343">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--volt,#d1fa38)] left-[301px] overflow-clip rounded-[20px] size-[40px] top-[144px]" data-node-id="232:2344" data-name="Check">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="232:2345" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="232:2346" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[196px]" data-node-id="232:2348" data-name="Set 3">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="232:2349">
            3
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[194px] w-[84px]" data-node-id="232:2350" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="232:2351">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[194px] w-[84px]" data-node-id="232:2352" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="232:2353">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--hairline,#e4e4e8)] border-solid left-[301px] rounded-[20px] size-[40px] top-[192px]" data-node-id="232:2354" data-name="Check" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[244px]" data-node-id="232:2355" data-name="Set 4">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="232:2356">
            4
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[242px] w-[84px]" data-node-id="232:2357" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="232:2358">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[242px] w-[84px]" data-node-id="232:2359" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="232:2360">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--hairline,#e4e4e8)] border-solid left-[301px] rounded-[20px] size-[40px] top-[240px]" data-node-id="232:2361" data-name="Check" />
        <div className="absolute content-stretch flex gap-[6px] items-center left-[18px] top-[292px]" data-node-id="232:2362" data-name="Add set">
          <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="232:2363" data-name="Icon/plus">
            <div className="absolute inset-[20%]" data-node-id="232:2364" data-name="Group">
              <div className="absolute inset-[-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup6} />
              </div>
            </div>
          </div>
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="232:2366">
            Add set
          </p>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[60px] left-[14px] overflow-clip rounded-[20px] top-[630px] w-[365px]" data-node-id="232:2367" data-name="Next exercise">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[14px]" data-node-id="232:2368" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="232:2369" data-name="Icon/dumbbell">
            <div className="absolute inset-[30%_15%]" data-node-id="232:2370" data-name="Group">
              <div className="absolute inset-[-10%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup7} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="232:2372">
          Overhead press
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="232:2373">
          Next · 3 sets
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[22px]" data-node-id="232:2374" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="232:2375" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup8} />
            </div>
          </div>
        </div>
      </div>
      <a className="absolute bg-[var(--pure,white)] block border border-[var(--hairline,#e4e4e8)] border-solid cursor-pointer h-[56px] left-[16px] overflow-clip rounded-[28px] top-[714px] w-[172px]" data-node-id="232:2377" data-name="Rest button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[85px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[18px] w-[172px]" data-node-id="232:2378">
          Rest timer
        </p>
      </a>
      <a className="absolute bg-[var(--volt,#d1fa38)] block cursor-pointer h-[56px] left-[205px] overflow-clip rounded-[28px] top-[714px] w-[172px]" data-node-id="232:2379" data-name="Finish button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[86px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[172px]" data-node-id="232:2380">
          Finish
        </p>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="232:2381" data-name="Home indicator" />
      <a className="absolute bg-[#1515155c] block cursor-pointer h-[852px] left-0 top-0 w-[393px]" data-node-id="232:2389" data-name="Dim" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="232:2287">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="232:2288" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="232:2289" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute backdrop-blur-[15px] bg-[#f2f2f4f0] h-[475px] left-0 overflow-clip rounded-tl-[34px] rounded-tr-[34px] shadow-[0px_-10px_36px_0px_#14141f29] top-[377px] w-[393px]" data-node-id="232:2390" data-name="Reorder sheet">
        <a className="absolute block cursor-pointer h-[76px] left-0 top-0 w-[393px]" data-node-id="232:2392" data-name="Sheet header">
          <div className="absolute bg-[#1515152e] h-[5px] left-[178.5px] rounded-[2.5px] top-[8px] w-[36px]" data-node-id="I232:2392;131:911" data-name="Grabber" />
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[24px] text-[color:var(--carbon,#151515)] text-left top-[28px] tracking-[-0.36px] whitespace-nowrap" data-node-id="I232:2392;131:912">
            Reorder
          </p>
          <div className="absolute left-[335px] size-[36px] top-[28px]" data-node-id="I232:2392;131:913" data-name="Close">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgClose} />
          </div>
          <div className="absolute left-[343px] overflow-clip size-[20px] top-[36px]" data-node-id="I232:2392;131:914" data-name="Icon/x">
            <div className="absolute inset-1/4" data-node-id="I232:2392;131:915" data-name="Group">
              <div className="absolute inset-[-8%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup9} />
              </div>
            </div>
          </div>
        </a>
        <div className="absolute content-stretch flex flex-col gap-[12px] items-start left-[16px] top-[84px] w-[361px]" data-node-id="232:2399" data-name="Content">
          <div className="bg-[var(--pure,white)] content-stretch flex flex-col items-start overflow-clip relative rounded-[24px] shrink-0 w-full" data-node-id="232:2400" data-name="Exercises">
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="232:2401" data-name="Reorder row">
              <div className="bg-[#ff633424] overflow-clip relative rounded-[14px] shrink-0 size-[28px]" data-node-id="232:2402" data-name="Remove">
                <div className="absolute bg-[var(--carbon,#151515)] h-[2px] left-[8px] rounded-[1px] top-[13px] w-[12px]" data-node-id="232:2403" data-name="Minus" />
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="232:2404" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="232:2405">
                  Bench press
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="232:2406">
                  4 sets
                </p>
              </div>
              <div className="overflow-clip relative shrink-0 size-[20px]" data-node-id="232:2407" data-name="Drag handle">
                <div className="absolute bg-[var(--muted,#6c6c73)] h-[2px] left-[2px] rounded-[1px] top-[4px] w-[16px]" data-node-id="232:2408" data-name="Line" />
                <div className="absolute bg-[var(--muted,#6c6c73)] h-[2px] left-[2px] rounded-[1px] top-[9px] w-[16px]" data-node-id="232:2409" data-name="Line" />
                <div className="absolute bg-[var(--muted,#6c6c73)] h-[2px] left-[2px] rounded-[1px] top-[14px] w-[16px]" data-node-id="232:2410" data-name="Line" />
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="232:2411" data-name="Hairline" />
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="232:2412" data-name="Reorder row">
              <div className="bg-[#ff633424] overflow-clip relative rounded-[14px] shrink-0 size-[28px]" data-node-id="232:2413" data-name="Remove">
                <div className="absolute bg-[var(--carbon,#151515)] h-[2px] left-[8px] rounded-[1px] top-[13px] w-[12px]" data-node-id="232:2414" data-name="Minus" />
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="232:2415" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="232:2416">
                  Overhead press
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="232:2417">
                  3 sets
                </p>
              </div>
              <div className="overflow-clip relative shrink-0 size-[20px]" data-node-id="232:2418" data-name="Drag handle">
                <div className="absolute bg-[var(--muted,#6c6c73)] h-[2px] left-[2px] rounded-[1px] top-[4px] w-[16px]" data-node-id="232:2419" data-name="Line" />
                <div className="absolute bg-[var(--muted,#6c6c73)] h-[2px] left-[2px] rounded-[1px] top-[9px] w-[16px]" data-node-id="232:2420" data-name="Line" />
                <div className="absolute bg-[var(--muted,#6c6c73)] h-[2px] left-[2px] rounded-[1px] top-[14px] w-[16px]" data-node-id="232:2421" data-name="Line" />
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="232:2422" data-name="Hairline" />
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="232:2423" data-name="Reorder row">
              <div className="bg-[#ff633424] overflow-clip relative rounded-[14px] shrink-0 size-[28px]" data-node-id="232:2424" data-name="Remove">
                <div className="absolute bg-[var(--carbon,#151515)] h-[2px] left-[8px] rounded-[1px] top-[13px] w-[12px]" data-node-id="232:2425" data-name="Minus" />
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="232:2426" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="232:2427">
                  Barbell row
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="232:2428">
                  3 sets
                </p>
              </div>
              <div className="overflow-clip relative shrink-0 size-[20px]" data-node-id="232:2429" data-name="Drag handle">
                <div className="absolute bg-[var(--muted,#6c6c73)] h-[2px] left-[2px] rounded-[1px] top-[4px] w-[16px]" data-node-id="232:2430" data-name="Line" />
                <div className="absolute bg-[var(--muted,#6c6c73)] h-[2px] left-[2px] rounded-[1px] top-[9px] w-[16px]" data-node-id="232:2431" data-name="Line" />
                <div className="absolute bg-[var(--muted,#6c6c73)] h-[2px] left-[2px] rounded-[1px] top-[14px] w-[16px]" data-node-id="232:2432" data-name="Line" />
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="232:2433" data-name="Hairline" />
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="232:2434" data-name="Reorder row">
              <div className="bg-[#ff633424] overflow-clip relative rounded-[14px] shrink-0 size-[28px]" data-node-id="232:2435" data-name="Remove">
                <div className="absolute bg-[var(--carbon,#151515)] h-[2px] left-[8px] rounded-[1px] top-[13px] w-[12px]" data-node-id="232:2436" data-name="Minus" />
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="232:2437" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="232:2438">
                  Biceps curl
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="232:2439">
                  2 sets
                </p>
              </div>
              <div className="overflow-clip relative shrink-0 size-[20px]" data-node-id="232:2440" data-name="Drag handle">
                <div className="absolute bg-[var(--muted,#6c6c73)] h-[2px] left-[2px] rounded-[1px] top-[4px] w-[16px]" data-node-id="232:2441" data-name="Line" />
                <div className="absolute bg-[var(--muted,#6c6c73)] h-[2px] left-[2px] rounded-[1px] top-[9px] w-[16px]" data-node-id="232:2442" data-name="Line" />
                <div className="absolute bg-[var(--muted,#6c6c73)] h-[2px] left-[2px] rounded-[1px] top-[14px] w-[16px]" data-node-id="232:2443" data-name="Line" />
              </div>
            </div>
            <div className="bg-[var(--hairline,#e4e4e8)] h-px relative shrink-0 w-full" data-node-id="232:2444" data-name="Hairline" />
            <div className="content-stretch flex gap-[12px] items-center px-[16px] py-[11px] relative shrink-0 w-full" data-node-id="232:2445" data-name="Reorder row">
              <div className="bg-[#ff633424] overflow-clip relative rounded-[14px] shrink-0 size-[28px]" data-node-id="232:2446" data-name="Remove">
                <div className="absolute bg-[var(--carbon,#151515)] h-[2px] left-[8px] rounded-[1px] top-[13px] w-[12px]" data-node-id="232:2447" data-name="Minus" />
              </div>
              <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[2px] items-start leading-[normal] min-w-px not-italic relative" data-node-id="232:2448" data-name="Text">
                <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="232:2449">
                  Triceps pushdown
                </p>
                <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[12px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="232:2450">
                  2 sets
                </p>
              </div>
              <div className="overflow-clip relative shrink-0 size-[20px]" data-node-id="232:2451" data-name="Drag handle">
                <div className="absolute bg-[var(--muted,#6c6c73)] h-[2px] left-[2px] rounded-[1px] top-[4px] w-[16px]" data-node-id="232:2452" data-name="Line" />
                <div className="absolute bg-[var(--muted,#6c6c73)] h-[2px] left-[2px] rounded-[1px] top-[9px] w-[16px]" data-node-id="232:2453" data-name="Line" />
                <div className="absolute bg-[var(--muted,#6c6c73)] h-[2px] left-[2px] rounded-[1px] top-[14px] w-[16px]" data-node-id="232:2454" data-name="Line" />
              </div>
            </div>
          </div>
          <a className="bg-[var(--volt,#d1fa38)] content-stretch cursor-pointer flex h-[56px] items-center justify-center overflow-clip relative rounded-[28px] shrink-0 w-full" data-node-id="232:2455" data-name="Button/Primary">
            <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[16px] text-[color:var(--carbon,#151515)] text-left whitespace-nowrap" data-node-id="232:2456">
              Done
            </p>
          </a>
        </div>
      </div>
    </div>
  );
}
