const assetPathPrefix = "https://www.figma.com/api/mcp/asset/5b156ad5-ba7b-4eff-a04e-9338c3cedfab";
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgRing = `${assetPathPrefix}/707097d44785df47.svg`;

type ProgressProps = {
  className?: string;
  step?: "5";
};

function Progress({ className, step = "5" }: ProgressProps) {
  return (
    <div className={className || "h-[4px] relative w-[164px]"} data-node-id="131:708">
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-0 rounded-[2px] top-0 w-[24px]" data-node-id="131:709" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[28px] rounded-[2px] top-0 w-[24px]" data-node-id="131:710" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[56px] rounded-[2px] top-0 w-[24px]" data-node-id="131:711" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[84px] rounded-[2px] top-0 w-[24px]" data-node-id="131:712" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[112px] rounded-[2px] top-0 w-[24px]" data-node-id="131:713" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[140px] rounded-[2px] top-0 w-[24px]" data-node-id="131:714" data-name="Tick" />
    </div>
  );
}

export default function Onboarding8BReadingYourData() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="215:2142" data-name="Onboarding 8b · Reading your data">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="215:2143" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.8%] whitespace-nowrap" data-node-id="215:2144">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="215:2145" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="215:2146" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <Progress className="absolute h-[4px] left-[114.5px] top-[72px] w-[164px]" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="215:2154" data-name="Home indicator" />
      <div className="absolute left-[172px] size-[48px] top-[318px]" data-node-id="215:2200" data-name="Ring">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRing} />
      </div>
      <div className="[word-break:break-word] absolute content-stretch flex flex-col gap-[10px] items-start leading-[normal] left-[32px] not-italic text-center top-[390px] w-[329px]" data-node-id="215:2203" data-name="Message">
        <p className="font-['Inter:Semi_Bold'] font-semibold relative shrink-0 text-[20px] text-[color:var(--carbon,#151515)] tracking-[-1%] w-full" data-node-id="215:2204">
          Reading your Apple Health data
        </p>
        <p className="font-['Inter:Regular'] font-normal relative shrink-0 text-[15px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="215:2205">
          This can take a few minutes. Keep RYFT open.
        </p>
      </div>
    </div>
  );
}
