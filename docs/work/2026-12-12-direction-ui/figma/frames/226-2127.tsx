const assetPathPrefix = "https://www.figma.com/api/mcp/asset/6d3b0e2a-0785-4880-8bd0-daf7149feb35";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgGroup1 = `${assetPathPrefix}/fab5741d205fc0af.svg`;
const imgGroup2 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;
const imgGroup3 = `${assetPathPrefix}/98b0543c6c127b15.svg`;
const imgGroup4 = `${assetPathPrefix}/b22eb2543f0dfbe5.svg`;
const imgGroup5 = `${assetPathPrefix}/c1423c74a2b33d1e.svg`;
const imgGroup6 = `${assetPathPrefix}/cd5d5b4189a76945.svg`;
const imgGroup7 = `${assetPathPrefix}/bb53860c6fd5f83e.svg`;
const imgGroup8 = `${assetPathPrefix}/35baf3eca23b3a36.svg`;
const imgGroup9 = `${assetPathPrefix}/19b10b053afb5800.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgClose = `${assetPathPrefix}/3fdf63344a964781.svg`;
const imgGroup10 = `${assetPathPrefix}/32206419a0425c3e.svg`;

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

export default function WorkoutStart() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="226:2127" data-name="Workout · Start">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="226:2128" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[196.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="226:2138">
        Select activity
      </p>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[36px] left-[16px] overflow-clip rounded-[18px] top-[104px] w-[83px]" data-node-id="226:2139" data-name="Chip Running">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[40.5px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="226:2140">
          Running
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[36px] left-[107px] overflow-clip rounded-[18px] top-[104px] w-[81px]" data-node-id="226:2141" data-name="Chip Walking">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[39.5px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="226:2142">
          Walking
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[36px] left-[196px] overflow-clip rounded-[18px] top-[104px] w-[78px]" data-node-id="226:2143" data-name="Chip Cycling">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[38px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="226:2144">
          Cycling
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[36px] left-[282px] overflow-clip rounded-[18px] top-[104px] w-[87px]" data-node-id="226:2145" data-name="Chip Strength">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[42.5px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="226:2146">
          Strength
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[36px] left-[377px] overflow-clip rounded-[18px] top-[104px] w-[98px]" data-node-id="226:2147" data-name="Chip Swimming">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="226:2148">
          Swimming
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[158px] whitespace-nowrap" data-node-id="226:2149">
        Most frequent
      </p>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[156px] left-[14px] overflow-clip rounded-[24px] top-[182px] w-[365px]" data-node-id="226:2150" data-name="Most frequent">
        <div className="absolute bg-[#ff633424] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="226:2151" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="226:2152" data-name="Icon/dumbbell">
            <div className="absolute inset-[30%_15%]" data-node-id="226:2153" data-name="Group">
              <div className="absolute inset-[-10%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[17px] whitespace-nowrap" data-node-id="226:2155">
          Strength training
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="226:2156" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="226:2157" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[291px]" data-node-id="226:2159" data-name="Hairline" />
        <div className="absolute bg-[#24a56724] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="226:2160" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="226:2161" data-name="Icon/run">
            <div className="absolute inset-[12.5%_17.5%_10%_22.5%]" data-node-id="226:2162" data-name="Group">
              <div className="absolute inset-[-5.16%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[69px] whitespace-nowrap" data-node-id="226:2165">
          Outdoor run
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="226:2166" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="226:2167" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[103px] w-[291px]" data-node-id="226:2169" data-name="Hairline" />
        <div className="absolute bg-[#7862e924] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[114px]" data-node-id="226:2170" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="226:2171" data-name="Icon/walk">
            <div className="absolute bottom-[10%] left-[32.5%] right-1/4 top-[12.5%]" data-node-id="226:2172" data-name="Group">
              <div className="absolute inset-[-5.16%_-9.41%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[121px] whitespace-nowrap" data-node-id="226:2175">
          Outdoor walk
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[122px]" data-node-id="226:2176" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="226:2177" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[358px] whitespace-nowrap" data-node-id="226:2179">
        Running
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[156px] left-[14px] overflow-clip rounded-[24px] top-[382px] w-[365px]" data-node-id="226:2180" data-name="Running">
        <div className="absolute bg-[#24a56724] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="226:2181" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="226:2182" data-name="Icon/run">
            <div className="absolute inset-[12.5%_17.5%_10%_22.5%]" data-node-id="226:2183" data-name="Group">
              <div className="absolute inset-[-5.16%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="226:2186">
          Indoor run
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="226:2187" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="226:2188" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[291px]" data-node-id="226:2190" data-name="Hairline" />
        <div className="absolute bg-[#24a56724] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="226:2191" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="226:2192" data-name="Icon/mountain">
            <div className="absolute inset-[35%_12.5%_20%_12.5%]" data-node-id="226:2193" data-name="Group">
              <div className="absolute inset-[-8.89%_-5.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="226:2195">
          Trail run
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="226:2196" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="226:2197" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[103px] w-[291px]" data-node-id="226:2199" data-name="Hairline" />
        <div className="absolute bg-[#24a56724] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[114px]" data-node-id="226:2200" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="226:2201" data-name="Icon/target">
            <div className="absolute inset-[15%]" data-node-id="226:2202" data-name="Group">
              <div className="absolute inset-[-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup6} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[121px] whitespace-nowrap" data-node-id="226:2205">
          Track run
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[122px]" data-node-id="226:2206" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="226:2207" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[558px] whitespace-nowrap" data-node-id="226:2209">
        Cycling
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[104px] left-[14px] overflow-clip rounded-[24px] top-[582px] w-[365px]" data-node-id="226:2210" data-name="Cycling">
        <div className="absolute bg-[#ff633424] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="226:2211" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="226:2212" data-name="Icon/bike">
            <div className="absolute bottom-[17.5%] left-[10%] right-[10%] top-1/4" data-node-id="226:2213" data-name="Group">
              <div className="absolute inset-[-6.96%_-5%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup7} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="226:2217">
          Outdoor ride
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="226:2218" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="226:2219" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[291px]" data-node-id="226:2221" data-name="Hairline" />
        <div className="absolute bg-[#ff633424] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="226:2222" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="226:2223" data-name="Icon/bike">
            <div className="absolute bottom-[17.5%] left-[10%] right-[10%] top-1/4" data-node-id="226:2224" data-name="Group">
              <div className="absolute inset-[-6.96%_-5%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup7} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="226:2228">
          Indoor ride
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="226:2229" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="226:2230" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[706px] whitespace-nowrap" data-node-id="226:2232">
        Walking
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[104px] left-[14px] overflow-clip rounded-[24px] top-[730px] w-[365px]" data-node-id="226:2233" data-name="Walking">
        <div className="absolute bg-[#7862e924] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="226:2234" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="226:2235" data-name="Icon/walk">
            <div className="absolute bottom-[10%] left-[32.5%] right-1/4 top-[12.5%]" data-node-id="226:2236" data-name="Group">
              <div className="absolute inset-[-5.16%_-9.41%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="226:2239">
          Indoor walk
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="226:2240" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="226:2241" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[291px]" data-node-id="226:2243" data-name="Hairline" />
        <div className="absolute bg-[#7862e924] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="226:2244" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="226:2245" data-name="Icon/mountain">
            <div className="absolute inset-[35%_12.5%_20%_12.5%]" data-node-id="226:2246" data-name="Group">
              <div className="absolute inset-[-8.89%_-5.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup8} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="226:2248">
          Hike
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="226:2249" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="226:2250" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      </div>
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[52px] left-[16px] overflow-clip rounded-[26px] shadow-[0px_8px_24px_0px_#14141f1f] top-[772px] w-[361px]" data-node-id="226:2252" data-name="Search">
        <div className="absolute left-[17px] overflow-clip size-[20px] top-[15px]" data-node-id="226:2253" data-name="Icon/search">
          <div className="absolute inset-[20%_17.5%_17.5%_20%]" data-node-id="226:2254" data-name="Group">
            <div className="absolute inset-[-6.4%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup9} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[47px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[16px] whitespace-nowrap" data-node-id="226:2257">
          Search activities
        </p>
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="226:2258" data-name="Home indicator" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[46px] left-[14px] top-[185px] w-[365px]" data-node-id="226:2259" data-name="Hit Strength training" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[46px] left-[14px] top-[237px] w-[365px]" data-node-id="226:2260" data-name="Hit Outdoor run" />
      <a className="absolute bg-[#1515155c] block cursor-pointer h-[852px] left-0 top-0 w-[393px]" data-node-id="226:2266" data-name="Dim" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="226:2129">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="226:2130" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="226:2131" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute backdrop-blur-[15px] bg-[#f2f2f4f0] cursor-pointer h-[346px] left-0 overflow-clip rounded-tl-[34px] rounded-tr-[34px] shadow-[0px_-10px_36px_0px_#14141f29] top-[506px] w-[393px]" data-node-id="226:2267" data-name="Start sheet">
        <a className="absolute block h-[76px] left-0 top-0 w-[393px]" data-node-id="226:2269" data-name="Sheet header">
          <div className="absolute bg-[#1515152e] h-[5px] left-[178.5px] rounded-[2.5px] top-[8px] w-[36px]" data-node-id="I226:2269;131:911" data-name="Grabber" />
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[24px] text-[color:var(--carbon,#151515)] text-left top-[28px] tracking-[-0.36px] whitespace-nowrap" data-node-id="I226:2269;131:912">
            Start workout
          </p>
          <div className="absolute left-[335px] size-[36px] top-[28px]" data-node-id="I226:2269;131:913" data-name="Close">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgClose} />
          </div>
          <div className="absolute left-[343px] overflow-clip size-[20px] top-[36px]" data-node-id="I226:2269;131:914" data-name="Icon/x">
            <div className="absolute inset-1/4" data-node-id="I226:2269;131:915" data-name="Group">
              <div className="absolute inset-[-8%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </a>
        <div className="absolute content-stretch flex flex-col gap-[12px] items-start left-[16px] top-[84px] w-[361px]" data-node-id="226:2276" data-name="Content">
          <a className="block h-[68px] relative shrink-0 w-[361px]" data-node-id="226:2277" data-name="Select row">
            <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[68px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I226:2277;208:2023" data-name="Row">
              <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-left top-[13px] whitespace-nowrap" data-node-id="I226:2277;208:2024">{`From today's plan`}</p>
              <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[17px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-left top-[37px] whitespace-nowrap" data-node-id="I226:2277;208:2025">
                Upper Body · 5 exercises · about 55 min
              </p>
              <div className="absolute left-[322px] overflow-clip size-[20px] top-[23px]" data-node-id="I226:2277;208:2027" data-name="Icon/right">
                <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="I226:2277;208:2028" data-name="Group">
                  <div className="absolute inset-[-6.67%_-13.33%]">
                    <img alt="" className="block max-w-none size-full" src={imgGroup10} />
                  </div>
                </div>
              </div>
            </div>
          </a>
          <a className="block h-[68px] relative shrink-0 w-[361px]" data-node-id="226:2284" data-name="Select row">
            <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[68px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I226:2284;208:2023" data-name="Row">
              <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-left top-[13px] whitespace-nowrap" data-node-id="I226:2284;208:2024">
                Repeat last session
              </p>
              <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[17px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-left top-[37px] whitespace-nowrap" data-node-id="I226:2284;208:2025">
                Strength · Upper Body · Thursday
              </p>
              <div className="absolute left-[322px] overflow-clip size-[20px] top-[23px]" data-node-id="I226:2284;208:2027" data-name="Icon/right">
                <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="I226:2284;208:2028" data-name="Group">
                  <div className="absolute inset-[-6.67%_-13.33%]">
                    <img alt="" className="block max-w-none size-full" src={imgGroup10} />
                  </div>
                </div>
              </div>
            </div>
          </a>
          <a className="block h-[68px] relative shrink-0 w-[361px]" data-node-id="226:2291" data-name="Select row">
            <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[68px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="I226:2291;208:2023" data-name="Row">
              <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-left top-[13px] whitespace-nowrap" data-node-id="I226:2291;208:2024">
                Empty session
              </p>
              <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[17px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-left top-[37px] whitespace-nowrap" data-node-id="I226:2291;208:2025">
                Add exercises as you go
              </p>
              <div className="absolute left-[322px] overflow-clip size-[20px] top-[23px]" data-node-id="I226:2291;208:2027" data-name="Icon/right">
                <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="I226:2291;208:2028" data-name="Group">
                  <div className="absolute inset-[-6.67%_-13.33%]">
                    <img alt="" className="block max-w-none size-full" src={imgGroup10} />
                  </div>
                </div>
              </div>
            </div>
          </a>
        </div>
      </div>
    </div>
  );
}
