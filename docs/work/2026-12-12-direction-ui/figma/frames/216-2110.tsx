const assetPathPrefix = "https://www.figma.com/api/mcp/asset/fd1a370f-e72e-415f-acf7-ffcbc3bf49b2";
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;

export default function Intro1Welcome() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="216:2110" data-name="Intro 1 · Welcome">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="216:2111" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.8%] whitespace-nowrap" data-node-id="216:2112">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="216:2113" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="216:2114" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="216:2121" data-name="Home indicator" />
      <div className="absolute h-[4px] left-[16px] overflow-clip top-[62px] w-[361px]" data-node-id="216:2151" data-name="Story progress">
        <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-0 rounded-[2px] top-0 w-[67px]" data-node-id="216:2152" data-name="Segment" />
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[74px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2153" data-name="Segment" />
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[147px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2154" data-name="Segment" />
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[221px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2155" data-name="Segment" />
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[294px] rounded-[2px] top-0 w-[67px]" data-node-id="216:2156" data-name="Segment" />
      </div>
      <div className="absolute content-stretch flex flex-col gap-[14px] items-center left-[32px] top-[290px] w-[329px]" data-node-id="216:2157" data-name="Message">
        <div className="bg-[var(--carbon,#151515)] overflow-clip relative rounded-[19px] shrink-0 size-[60px]" data-node-id="216:2158" data-name="RYFT">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[24px] text-[color:var(--volt,#d1fa38)] top-[15px] tracking-[-1.5%] whitespace-nowrap" data-node-id="216:2159">
            R
          </p>
        </div>
        <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[34px] min-w-full not-italic relative shrink-0 text-[28px] text-[color:var(--carbon,#151515)] text-center tracking-[-2%] w-[min-content]" data-node-id="216:2160">
          Welcome to RYFT
        </p>
        <p className="[word-break:break-word] font-['Inter:Regular'] font-normal leading-[normal] min-w-full not-italic relative shrink-0 text-[15px] text-[color:var(--muted,#6c6c73)] text-center w-[min-content]" data-node-id="216:2161">
          Four scores, every morning. Here is what each one means.
        </p>
      </div>
      <a className="absolute bg-[var(--volt,#d1fa38)] block cursor-pointer h-[56px] left-[16px] overflow-clip rounded-[28px] top-[762px] w-[361px]" data-node-id="216:2162" data-name="Button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="216:2163">
          Get started
        </p>
      </a>
    </div>
  );
}
