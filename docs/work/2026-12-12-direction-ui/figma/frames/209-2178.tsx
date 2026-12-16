const assetPathPrefix = "https://www.figma.com/api/mcp/asset/5cdc530c-afe5-4446-8559-4cdea8a81a7c";
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup = `${assetPathPrefix}/43cf0ada7c54f2cb.svg`;
const imgLink = `${assetPathPrefix}/7a2194401e42e14d.svg`;
const imgGroup1 = `${assetPathPrefix}/7d95ea8dacc784a7.svg`;
const imgProgressDots = `${assetPathPrefix}/c7aad7a7de2c5376.svg`;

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

export default function Connect3Connecting() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="209:2178" data-name="Connect 3 · Connecting">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="209:2179" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="209:2180">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="209:2181" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="209:2182" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <Progress className="absolute h-[4px] left-[114.5px] top-[72px] w-[164px]" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="209:2190" data-name="Home indicator" />
      <div className="absolute bg-[var(--pure,white)] left-[122.5px] overflow-clip rounded-[19px] size-[60px] top-[104px]" data-node-id="209:2191" data-name="Device">
        <div className="absolute left-[15px] overflow-clip size-[30px] top-[15px]" data-node-id="209:2192" data-name="Icon/watch">
          <div className="absolute inset-[12.5%_27.5%]" data-node-id="209:2193" data-name="Group">
            <div className="absolute inset-[-4.67%_-7.78%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] left-[210.5px] overflow-clip rounded-[19px] size-[60px] top-[104px]" data-node-id="209:2196" data-name="RYFT">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[24px] text-[color:var(--volt,#d1fa38)] top-[15px] tracking-[-0.36px] whitespace-nowrap" data-node-id="209:2197">
          R
        </p>
      </div>
      <div className="absolute left-[180.5px] size-[32px] top-[118px]" data-node-id="209:2198" data-name="Link">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgLink} />
      </div>
      <div className="absolute left-[188.5px] overflow-clip size-[16px] top-[126px]" data-node-id="209:2199" data-name="Icon/link">
        <div className="absolute inset-[18.95%]" data-node-id="209:2200" data-name="Group">
          <div className="absolute inset-[-6.44%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup1} />
          </div>
        </div>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[180px] tracking-[-0.56px] w-[329px]" data-node-id="209:2202">
        Finishing the connection
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[258px] w-[313px]" data-node-id="209:2203">
        This takes a moment. Keep RYFT open.
      </p>
      <div className="absolute h-[8px] left-[172px] top-[342px] w-[49px]" data-node-id="209:2252" data-name="Progress dots">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgProgressDots} />
      </div>
    </div>
  );
}
