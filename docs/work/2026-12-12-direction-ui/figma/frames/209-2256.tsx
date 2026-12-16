const assetPathPrefix = "https://www.figma.com/api/mcp/asset/971a6886-5bfd-40e8-aca0-e156f9fb1e7d";
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup = `${assetPathPrefix}/43cf0ada7c54f2cb.svg`;
const imgLink = `${assetPathPrefix}/7a2194401e42e14d.svg`;
const imgGroup1 = `${assetPathPrefix}/7d95ea8dacc784a7.svg`;
const imgGroup2 = `${assetPathPrefix}/8cc0c1051a35f730.svg`;
const imgGroup3 = `${assetPathPrefix}/e00607d2ab821aad.svg`;
const imgGroup4 = `${assetPathPrefix}/ac8497a6a1ea6ece.svg`;

type ProgressProps = {
  className?: string;
  step?: "4";
};

function Progress({ className, step = "4" }: ProgressProps) {
  return (
    <div className={className || "h-[4px] relative w-[164px]"} data-node-id="131:701">
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-0 rounded-[2px] top-0 w-[24px]" data-node-id="131:702" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[28px] rounded-[2px] top-0 w-[24px]" data-node-id="131:703" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[56px] rounded-[2px] top-0 w-[24px]" data-node-id="131:704" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[84px] rounded-[2px] top-0 w-[24px]" data-node-id="131:705" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[112px] rounded-[2px] top-0 w-[24px]" data-node-id="131:706" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[140px] rounded-[2px] top-0 w-[24px]" data-node-id="131:707" data-name="Tick" />
    </div>
  );
}

export default function Connect4Connected() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="209:2256" data-name="Connect 4 · Connected">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="209:2257" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="209:2258">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="209:2259" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="209:2260" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <Progress className="absolute h-[4px] left-[114.5px] top-[72px] w-[164px]" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="209:2268" data-name="Home indicator" />
      <div className="absolute bg-[var(--pure,white)] left-[122.5px] overflow-clip rounded-[19px] size-[60px] top-[104px]" data-node-id="209:2269" data-name="Device">
        <div className="absolute left-[15px] overflow-clip size-[30px] top-[15px]" data-node-id="209:2270" data-name="Icon/watch">
          <div className="absolute inset-[12.5%_27.5%]" data-node-id="209:2271" data-name="Group">
            <div className="absolute inset-[-4.67%_-7.78%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] left-[210.5px] overflow-clip rounded-[19px] size-[60px] top-[104px]" data-node-id="209:2274" data-name="RYFT">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[24px] text-[color:var(--volt,#d1fa38)] top-[15px] tracking-[-0.36px] whitespace-nowrap" data-node-id="209:2275">
          R
        </p>
      </div>
      <div className="absolute left-[180.5px] size-[32px] top-[118px]" data-node-id="209:2276" data-name="Link">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgLink} />
      </div>
      <div className="absolute left-[188.5px] overflow-clip size-[16px] top-[126px]" data-node-id="209:2277" data-name="Icon/link">
        <div className="absolute inset-[18.95%]" data-node-id="209:2278" data-name="Group">
          <div className="absolute inset-[-6.44%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup1} />
          </div>
        </div>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[180px] tracking-[-0.56px] w-[329px]" data-node-id="209:2280">
        Garmin is connected
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[224px] w-[313px]" data-node-id="209:2281">
        New nights and workouts now arrive straight from Garmin Connect. Next, allow Apple Health for your history.
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[180px] left-[16px] overflow-clip rounded-[24px] top-[314px] w-[361px]" data-node-id="209:2282" data-name="Promises">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[14px]" data-node-id="209:2283" data-name="Icon tile">
          <div className="absolute left-[6px] overflow-clip size-[20px] top-[6px]" data-node-id="209:2330" data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" data-node-id="209:2331" data-name="Group">
              <div className="absolute inset-[-8.89%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup2} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="209:2288">
          Connected
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="209:2289">
          Data arrives on Garmin’s schedule.
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[59px] w-[287px]" data-node-id="209:2290" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[74px]" data-node-id="209:2291" data-name="Icon tile">
          <div className="absolute left-[6px] overflow-clip size-[20px] top-[6px]" data-node-id="209:2333" data-name="Icon/calendar">
            <div className="absolute inset-[15%_17.5%_17.5%_17.5%]" data-node-id="209:2334" data-name="Group">
              <div className="absolute inset-[-5.93%_-6.15%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[71px] whitespace-nowrap" data-node-id="209:2296">
          From today on
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[92px] whitespace-nowrap" data-node-id="209:2297">
          Your history still comes from Apple Health.
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[119px] w-[287px]" data-node-id="209:2298" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[134px]" data-node-id="209:2299" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="209:2300" data-name="Icon/x">
            <div className="absolute inset-1/4" data-node-id="209:2301" data-name="Group">
              <div className="absolute inset-[-8%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[131px] whitespace-nowrap" data-node-id="209:2303">
          Disconnect at any time
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[152px] whitespace-nowrap" data-node-id="209:2304">
          In Profile → Devices and sync.
        </p>
      </div>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[714px] w-[361px]" data-node-id="209:2313" data-name="CTA">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I209:2313;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I209:2313;131:621">
            Continue
          </p>
        </div>
      </a>
    </div>
  );
}
