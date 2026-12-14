const assetPathPrefix = "https://www.figma.com/api/mcp/asset/732a9721-2314-4584-b97a-455bfd7927fc";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgEmptyIcon = `${assetPathPrefix}/b75e5fe677d052d0.svg`;
const imgGroup1 = `${assetPathPrefix}/fca90aebfbf1b8f5.svg`;
const imgGroup2 = `${assetPathPrefix}/543bb2ed6dd83f18.svg`;
const imgGroup3 = `${assetPathPrefix}/ff9ed72b92838778.svg`;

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

export default function SelectActivityNoResults() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="144:3009" data-name="Select activity · No results">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="144:3010" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="144:3011">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="144:3012" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="144:3013" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[196.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="144:3026">
        Select activity
      </p>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[36px] left-[16px] overflow-clip rounded-[18px] top-[104px] w-[83px]" data-node-id="144:3027" data-name="Chip Running">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[40.5px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="144:3028">
          Running
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[36px] left-[107px] overflow-clip rounded-[18px] top-[104px] w-[81px]" data-node-id="144:3029" data-name="Chip Walking">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[39.5px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="144:3030">
          Walking
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[36px] left-[196px] overflow-clip rounded-[18px] top-[104px] w-[78px]" data-node-id="144:3031" data-name="Chip Cycling">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[38px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="144:3032">
          Cycling
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[36px] left-[282px] overflow-clip rounded-[18px] top-[104px] w-[87px]" data-node-id="144:3033" data-name="Chip Strength">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[42.5px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="144:3034">
          Strength
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[36px] left-[377px] overflow-clip rounded-[18px] top-[104px] w-[98px]" data-node-id="144:3035" data-name="Chip Swimming">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="144:3036">
          Swimming
        </p>
      </div>
      <div className="absolute h-[240px] left-0 overflow-clip top-[220px] w-[393px]" data-node-id="144:3037" data-name="Result">
        <div className="absolute left-[168.5px] size-[56px] top-0" data-node-id="144:3038" data-name="Empty icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgEmptyIcon} />
        </div>
        <div className="absolute left-[184.5px] overflow-clip size-[24px] top-[16px]" data-node-id="144:3039" data-name="Icon/search">
          <div className="absolute inset-[20%_17.5%_17.5%_20%]" data-node-id="144:3040" data-name="Group">
            <div className="absolute inset-[-6%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[18px] text-[color:var(--carbon,#151515)] text-center top-[70px] whitespace-nowrap" data-node-id="144:3043">
          Nothing called “padel”
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[18px] left-[196.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[98px] w-[280px]" data-node-id="144:3044">
          Try another word, or log it as Other.
        </p>
        <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[40px] left-[147px] overflow-clip rounded-[20px] top-[132px] w-[100px]" data-node-id="144:3046" data-name="Action Use Other">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[50px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[12px] whitespace-nowrap" data-node-id="144:3045">
            Use Other
          </p>
        </a>
      </div>
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[52px] left-[16px] overflow-clip rounded-[26px] shadow-[0px_8px_24px_0px_#14141f1f] top-[772px] w-[361px]" data-node-id="144:3047" data-name="Search">
        <div className="absolute left-[17px] overflow-clip size-[20px] top-[15px]" data-node-id="144:3048" data-name="Icon/search">
          <div className="absolute inset-[20%_17.5%_17.5%_20%]" data-node-id="144:3049" data-name="Group">
            <div className="absolute inset-[-6.4%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[47px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[16px] whitespace-nowrap" data-node-id="144:3052">
          padel
        </p>
        <div className="absolute left-[324px] overflow-clip size-[20px] top-[15px]" data-node-id="144:3053" data-name="Icon/x">
          <div className="absolute inset-1/4" data-node-id="144:3054" data-name="Group">
            <div className="absolute inset-[-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="144:3056" data-name="Home indicator" />
    </div>
  );
}