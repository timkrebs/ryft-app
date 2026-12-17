const assetPathPrefix = "https://www.figma.com/api/mcp/asset/cb2462d0-236c-467c-9855-2b7c2bfff962";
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

export default function WorkoutRest() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="176:2001" data-name="Workout · Rest">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="176:2002" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="176:2003">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="176:2004" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="176:2005" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid left-[16px] overflow-clip rounded-[20px] shadow-[0px_8px_24px_0px_#14141f1f] size-[40px] top-[54px]" data-node-id="176:2012" data-name="Minimise">
        <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="176:2013" data-name="Icon/down">
          <div className="absolute bottom-[35%] left-1/4 right-1/4 top-[40%]" data-node-id="176:2014" data-name="Group">
            <div className="absolute inset-[-16%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </div>
      <CircleButton className="absolute left-[337px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="176:2023">
        Strength · Upper Body
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[52px] text-[color:var(--carbon,#151515)] text-center top-[106px] tracking-[-1.56px] whitespace-nowrap" data-node-id="176:2024">
        26:02
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[170px] whitespace-nowrap" data-node-id="176:2025">
        Duration
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[204px] w-[178px]" data-node-id="176:2026" data-name="Heart rate">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="176:2027" data-name="Icon/heart">
          <div className="absolute inset-[22.9%_17.46%_17.5%_17.46%]" data-node-id="176:2028" data-name="Group">
            <div className="absolute inset-[-6.71%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="176:2030">
          Heart rate
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="176:2031">
          118
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[46px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="176:2032">
          bpm
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[201px] overflow-clip rounded-[24px] top-[204px] w-[178px]" data-node-id="176:2033" data-name="Volume">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="176:2034" data-name="Icon/dumbbell">
          <div className="absolute inset-[30%_15%]" data-node-id="176:2035" data-name="Group">
            <div className="absolute inset-[-10%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="176:2037">
          Volume
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="176:2038">
          3,320
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[69px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="176:2039">
          kg
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[330px] left-[14px] overflow-clip rounded-[24px] top-[290px] w-[365px]" data-node-id="176:2040" data-name="Exercise">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[16px] whitespace-nowrap" data-node-id="176:2041">
          Bench press
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[42px] whitespace-nowrap" data-node-id="176:2042">
          Exercise 2 of 5 · last time 60 kg × 8
        </p>
        <div className="absolute left-[331px] overflow-clip size-[20px] top-[18px]" data-node-id="176:2043" data-name="Icon/more">
          <div className="absolute inset-[47%_22%]" data-node-id="176:2044" data-name="Group">
            <div className="absolute inset-[-66.67%_-7.14%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[72px] whitespace-nowrap" data-node-id="176:2048">
          Set
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[126.5px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[72px] whitespace-nowrap" data-node-id="176:2049">
          kg
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[226.5px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[72px] whitespace-nowrap" data-node-id="176:2050">
          Reps
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[100px]" data-node-id="176:2051" data-name="Set 1">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="176:2052">
            1
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[98px] w-[84px]" data-node-id="176:2053" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="176:2054">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[98px] w-[84px]" data-node-id="176:2055" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="176:2056">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--carbon,#151515)] left-[301px] overflow-clip rounded-[20px] size-[40px] top-[96px]" data-node-id="176:2057" data-name="Check">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="176:2058" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="176:2059" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[148px]" data-node-id="176:2061" data-name="Set 2">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="176:2062">
            2
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[146px] w-[84px]" data-node-id="176:2063" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="176:2064">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[146px] w-[84px]" data-node-id="176:2065" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="176:2066">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--carbon,#151515)] left-[301px] overflow-clip rounded-[20px] size-[40px] top-[144px]" data-node-id="176:2067" data-name="Check">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="176:2068" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="176:2069" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[196px]" data-node-id="176:2071" data-name="Set 3">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="176:2072">
            3
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[36px] left-[84px] overflow-clip rounded-[12px] top-[194px] w-[84px]" data-node-id="176:2073" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[40.5px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[7.5px] whitespace-nowrap" data-node-id="176:2074">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--carbon,#151515)] border-solid h-[36px] left-[184px] overflow-clip rounded-[12px] top-[194px] w-[84px]" data-node-id="176:2075" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[40.5px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-center top-[7.5px] whitespace-nowrap" data-node-id="176:2076">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--volt,#d1fa38)] left-[301px] overflow-clip rounded-[20px] size-[40px] top-[192px]" data-node-id="176:2077" data-name="Check">
          <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="176:2078" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="176:2079" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[18px] overflow-clip rounded-[16px] size-[32px] top-[244px]" data-node-id="176:2081" data-name="Set 4">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[8px] whitespace-nowrap" data-node-id="176:2082">
            4
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[84px] overflow-clip rounded-[12px] top-[242px] w-[84px]" data-node-id="176:2083" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="176:2084">
            60
          </p>
        </div>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-[184px] overflow-clip rounded-[12px] top-[242px] w-[84px]" data-node-id="176:2085" data-name="Field">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[42px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[9px] whitespace-nowrap" data-node-id="176:2086">
            8
          </p>
        </div>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--hairline,#e4e4e8)] border-solid left-[301px] rounded-[20px] size-[40px] top-[240px]" data-node-id="176:2087" data-name="Check" />
        <div className="absolute content-stretch flex gap-[6px] items-center left-[18px] top-[292px]" data-node-id="176:2088" data-name="Add set">
          <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="176:2089" data-name="Icon/plus">
            <div className="absolute inset-[20%]" data-node-id="176:2090" data-name="Group">
              <div className="absolute inset-[-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup6} />
              </div>
            </div>
          </div>
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="176:2092">
            Add set
          </p>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[60px] left-[14px] overflow-clip rounded-[20px] top-[630px] w-[365px]" data-node-id="176:2093" data-name="Next exercise">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[14px]" data-node-id="176:2094" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="176:2095" data-name="Icon/dumbbell">
            <div className="absolute inset-[30%_15%]" data-node-id="176:2096" data-name="Group">
              <div className="absolute inset-[-10%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup7} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="176:2098">
          Overhead press
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="176:2099">
          Next · 3 sets
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[22px]" data-node-id="176:2100" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="176:2101" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup8} />
            </div>
          </div>
        </div>
      </div>
      <a className="absolute bg-[var(--carbon,#151515)] block cursor-pointer h-[84px] left-[16px] overflow-clip rounded-[28px] top-[704px] w-[361px]" data-node-id="176:2103" data-name="Rest bar">
        <div className="absolute content-stretch flex h-[48px] items-center justify-between left-[20px] top-[12px] w-[321px]" data-node-id="176:2104" data-name="Row">
          <div className="[word-break:break-word] content-stretch flex flex-col items-start leading-[normal] not-italic relative shrink-0 text-left whitespace-nowrap" data-node-id="176:2105" data-name="Time">
            <p className="font-['Inter:Medium'] font-medium relative shrink-0 text-[#c9c9cf] text-[12px]" data-node-id="176:2106">
              Rest
            </p>
            <p className="font-['Inter:Semi_Bold'] font-semibold relative shrink-0 text-[30px] text-[color:var(--pure,white)] tracking-[-0.9px]" data-node-id="176:2107">
              1:12
            </p>
          </div>
          <div className="content-stretch flex gap-[8px] items-center relative shrink-0" data-node-id="176:2108" data-name="Actions">
            <div className="bg-[#ffffff24] content-stretch flex h-[36px] items-center overflow-clip px-[12px] relative rounded-[18px] shrink-0" data-node-id="176:2109" data-name="Pill −15">
              <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--pure,white)] text-left whitespace-nowrap" data-node-id="176:2110">
                −15
              </p>
            </div>
            <div className="bg-[#ffffff24] content-stretch flex h-[36px] items-center overflow-clip px-[12px] relative rounded-[18px] shrink-0" data-node-id="176:2111" data-name="Pill +15">
              <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--pure,white)] text-left whitespace-nowrap" data-node-id="176:2112">
                +15
              </p>
            </div>
            <div className="bg-[var(--volt,#d1fa38)] content-stretch cursor-pointer flex h-[36px] items-center overflow-clip px-[14px] relative rounded-[18px] shrink-0" data-node-id="176:2113" data-name="Skip">
              <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] text-left whitespace-nowrap" data-node-id="176:2114">
                Skip
              </p>
            </div>
          </div>
        </div>
        <div className="absolute bg-[#ffffff2e] h-[4px] left-[20px] rounded-[2px] top-[70px] w-[321px]" data-node-id="176:2115" data-name="Track" />
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[4px] left-[20px] rounded-[2px] top-[70px] w-[128px]" data-node-id="176:2116" data-name="Progress" />
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="176:2117" data-name="Home indicator" />
    </div>
  );
}
