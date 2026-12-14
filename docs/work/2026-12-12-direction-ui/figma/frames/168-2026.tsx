const assetPathPrefix = "https://www.figma.com/api/mcp/asset/310c90ae-5e0e-4caa-a955-5dccfd4656db";
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgMarkLabel = `${assetPathPrefix}/eea64a9e051f9acf.svg`;

export default function Launch2Mark() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="168:2026" data-name="Launch 2 · Mark">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="168:2027" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="168:2028">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="168:2029" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="168:2030" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="168:2169" data-name="Home indicator" />
      <div className="absolute bg-[var(--volt,#d1fa38)] left-[140.5px] rounded-[25px] size-[112px] top-[370px]" data-node-id="168:2170" data-name="Mark" />
      <div className="absolute h-[17.287px] left-[159.5px] top-[417.36px] w-[74px]" data-node-id="168:2173" data-name="Mark label">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMarkLabel} />
      </div>
    </div>
  );
}
