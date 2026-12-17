const assetPathPrefix = "https://www.figma.com/api/mcp/asset/b28629ca-5841-473e-82b3-174d18d5be79";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/d03b2c9fba3976ea.svg`;
const imgGroup2 = `${assetPathPrefix}/504fe269ffa76140.svg`;
const imgGroup3 = `${assetPathPrefix}/9e759db23d710c5d.svg`;
const imgStateDot = `${assetPathPrefix}/270fcf3a03e7e763.svg`;
const imgGroup4 = `${assetPathPrefix}/d35e652bbd0c66f4.svg`;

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

export default function JournalHabitsAndEffects() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="178:2064" data-name="Journal · Habits and effects">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="178:2065" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="178:2066">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="178:2067" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="178:2068" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="178:2080">
        Journal
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[112px] left-[14px] overflow-clip rounded-[24px] top-[104px] w-[365px]" data-node-id="178:2081" data-name="Week">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="178:2082">
          Last 7 days
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[347px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-right top-[16px] whitespace-nowrap" data-node-id="178:2083">
          5 of 7 answered
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[32px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[46px] whitespace-nowrap" data-node-id="178:2084">
          Sat
        </p>
        <div className="absolute bg-[var(--carbon,#151515)] left-[18px] overflow-clip rounded-[14px] size-[28px] top-[66px]" data-node-id="178:2085" data-name="Day sat">
          <div className="absolute left-[7px] overflow-clip size-[14px] top-[7px]" data-node-id="178:2086" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="178:2087" data-name="Group">
              <div className="absolute inset-[-10%_-7.5%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[82.5px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[46px] whitespace-nowrap" data-node-id="178:2089">
          Sun
        </p>
        <div className="absolute bg-[var(--carbon,#151515)] left-[68px] overflow-clip rounded-[14px] size-[28px] top-[66px]" data-node-id="178:2090" data-name="Day sun">
          <div className="absolute left-[7px] overflow-clip size-[14px] top-[7px]" data-node-id="178:2091" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="178:2092" data-name="Group">
              <div className="absolute inset-[-10%_-7.5%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[132px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[46px] whitespace-nowrap" data-node-id="178:2094">
          Mon
        </p>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--hairline,#e4e4e8)] border-solid left-[118px] rounded-[14px] size-[28px] top-[66px]" data-node-id="178:2095" data-name="Day mon" />
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[182px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[46px] whitespace-nowrap" data-node-id="178:2096">
          Tue
        </p>
        <div className="absolute bg-[var(--carbon,#151515)] left-[169px] overflow-clip rounded-[14px] size-[28px] top-[66px]" data-node-id="178:2097" data-name="Day tue">
          <div className="absolute left-[7px] overflow-clip size-[14px] top-[7px]" data-node-id="178:2098" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="178:2099" data-name="Group">
              <div className="absolute inset-[-10%_-7.5%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[233px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[46px] whitespace-nowrap" data-node-id="178:2101">
          Wed
        </p>
        <div className="absolute bg-[var(--carbon,#151515)] left-[219px] overflow-clip rounded-[14px] size-[28px] top-[66px]" data-node-id="178:2102" data-name="Day wed">
          <div className="absolute left-[7px] overflow-clip size-[14px] top-[7px]" data-node-id="178:2103" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="178:2104" data-name="Group">
              <div className="absolute inset-[-10%_-7.5%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[283.5px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[46px] whitespace-nowrap" data-node-id="178:2106">
          Thu
        </p>
        <div className="absolute bg-[var(--carbon,#151515)] left-[269px] overflow-clip rounded-[14px] size-[28px] top-[66px]" data-node-id="178:2107" data-name="Day thu">
          <div className="absolute left-[7px] overflow-clip size-[14px] top-[7px]" data-node-id="178:2108" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="178:2109" data-name="Group">
              <div className="absolute inset-[-10%_-7.5%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[333px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-center top-[46px] whitespace-nowrap" data-node-id="178:2111">
          Fri
        </p>
        <div className="absolute bg-[var(--pure,white)] border-[1.5px] border-[var(--hairline,#e4e4e8)] border-solid left-[319px] rounded-[14px] size-[28px] top-[66px]" data-node-id="178:2112" data-name="Day fri" />
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[58px] left-[14px] overflow-clip rounded-[20px] top-[226px] w-[365px]" data-node-id="178:2113" data-name="Journal prompt">
        <div className="absolute bg-[#d1fa3880] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="178:2114" data-name="Icon tile">
          <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="178:2115" data-name="Icon/note">
            <div className="absolute inset-[15.06%_15.06%_20%_20%]" data-node-id="178:2116" data-name="Group">
              <div className="absolute inset-[-6.16%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup2} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-left top-[11px] whitespace-nowrap" data-node-id="178:2119">
          How was yesterday?
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[31px] whitespace-nowrap" data-node-id="178:2120">
          Not answered yet
        </p>
        <div className="absolute left-[335px] overflow-clip size-[20px] top-[19px]" data-node-id="178:2121" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="178:2122" data-name="Group">
            <div className="absolute inset-[-6.67%_-13.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[26px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[304px] whitespace-nowrap" data-node-id="178:2124">
        What changes your mornings
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[320px] left-[14px] overflow-clip rounded-[24px] top-[328px] w-[365px]" data-node-id="178:2125" data-name="Effects">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[12px] whitespace-nowrap" data-node-id="178:2126">
          Alcohol
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[34px] whitespace-nowrap" data-node-id="178:2127">
          12 days with, 31 without
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[349px] not-italic text-[18px] text-[color:var(--carbon,#151515)] text-right top-[10px] whitespace-nowrap" data-node-id="178:2128">
          −14
        </p>
        <div className="absolute left-[304px] size-[6px] top-[18px]" data-node-id="178:2129" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[349px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[35px] whitespace-nowrap" data-node-id="178:2130">
          Recovery
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[63px] w-[333px]" data-node-id="178:2131" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[76px] whitespace-nowrap" data-node-id="178:2132">
          Stress
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[98px] whitespace-nowrap" data-node-id="178:2133">
          9 days with, 34 without
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[349px] not-italic text-[18px] text-[color:var(--carbon,#151515)] text-right top-[74px] whitespace-nowrap" data-node-id="178:2134">
          −9
        </p>
        <div className="absolute left-[313px] size-[6px] top-[82px]" data-node-id="178:2135" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[349px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[99px] whitespace-nowrap" data-node-id="178:2136">
          Recovery
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[127px] w-[333px]" data-node-id="178:2137" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[140px] whitespace-nowrap" data-node-id="178:2138">
          Late meal
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[162px] whitespace-nowrap" data-node-id="178:2139">
          14 days with, 29 without
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[349px] not-italic text-[18px] text-[color:var(--carbon,#151515)] text-right top-[138px] whitespace-nowrap" data-node-id="178:2140">
          −6
        </p>
        <div className="absolute left-[313px] size-[6px] top-[146px]" data-node-id="178:2141" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[349px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[163px] whitespace-nowrap" data-node-id="178:2142">
          Recovery
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[191px] w-[333px]" data-node-id="178:2143" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[204px] whitespace-nowrap" data-node-id="178:2144">
          Caffeine
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[226px] whitespace-nowrap" data-node-id="178:2145">
          38 days with, 5 without
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[349px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-right top-[217px] whitespace-nowrap" data-node-id="178:2146">
          No clear effect
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[255px] w-[333px]" data-node-id="178:2147" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[268px] whitespace-nowrap" data-node-id="178:2148">
          Screen before bed
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[290px] whitespace-nowrap" data-node-id="178:2149">
          Needs 3 more days with it
        </p>
        <div className="absolute left-[331px] overflow-clip size-[18px] top-[279px]" data-node-id="178:2150" data-name="Icon/lock">
          <div className="absolute inset-[17.5%_22.5%_15%_22.5%]" data-node-id="178:2151" data-name="Group">
            <div className="absolute inset-[-5.93%_-7.27%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup4} />
            </div>
          </div>
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[660px] w-[349px]" data-node-id="178:2154">
        From the last 90 days: mornings after a day with the habit against mornings without.
      </p>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="178:2155" data-name="Home indicator" />
    </div>
  );
}
