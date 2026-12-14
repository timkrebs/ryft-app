const assetPathPrefix = "https://www.figma.com/api/mcp/asset/495a39d2-97d7-4360-a5b9-c0e8c3eccd93";
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgDone = `${assetPathPrefix}/aef84f9691cac7e0.svg`;
const imgGroup = `${assetPathPrefix}/39ee2f441db26024.svg`;
const imgStep = `${assetPathPrefix}/d92a600a68ff6b72.svg`;
const imgStep1 = `${assetPathPrefix}/8ef21bf64092c0dd.svg`;

type ProgressProps = {
  className?: string;
  step?: "6";
};

function Progress({ className, step = "6" }: ProgressProps) {
  return (
    <div className={className || "h-[4px] relative w-[164px]"} data-node-id="131:715">
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-0 rounded-[2px] top-0 w-[24px]" data-node-id="131:716" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[28px] rounded-[2px] top-0 w-[24px]" data-node-id="131:717" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[56px] rounded-[2px] top-0 w-[24px]" data-node-id="131:718" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[84px] rounded-[2px] top-0 w-[24px]" data-node-id="131:719" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[112px] rounded-[2px] top-0 w-[24px]" data-node-id="131:720" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[140px] rounded-[2px] top-0 w-[24px]" data-node-id="131:721" data-name="Tick" />
    </div>
  );
}

export default function Onboarding11AllSet() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="132:1262" data-name="Onboarding 11 · All set">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="132:1263" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="132:1264">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="132:1265" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="132:1266" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <Progress className="absolute h-[4px] left-[114.5px] top-[72px] w-[164px]" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="132:1280" data-name="Home indicator" />
      <div className="absolute left-[160.5px] size-[72px] top-[112px]" data-node-id="132:1281" data-name="Done">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDone} />
      </div>
      <div className="absolute left-[178.5px] overflow-clip size-[36px] top-[130px]" data-node-id="132:1282" data-name="Icon/check">
        <div className="absolute inset-[27.5%_20%]" data-node-id="132:1283" data-name="Group">
          <div className="absolute inset-[-11.11%_-8.33%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup} />
          </div>
        </div>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[204px] tracking-[-0.56px] w-[329px]" data-node-id="132:1285">{`You're all set`}</p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[248px] w-[313px]" data-node-id="132:1286">
        Here is what happens next.
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[216px] left-[16px] overflow-clip rounded-[24px] top-[294px] w-[361px]" data-node-id="132:1287" data-name="Next">
        <div className="absolute left-[20px] size-[12px] top-[25px]" data-node-id="132:1288" data-name="Step">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStep} />
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[40px] left-[25px] rounded-[1px] top-[43px] w-[2px]" data-node-id="132:1289" data-name="Line" />
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[46px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[20px] whitespace-nowrap" data-node-id="132:1290">
          Tonight
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[46px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[42px] whitespace-nowrap" data-node-id="132:1291">
          Wear your device to bed.
        </p>
        <div className="absolute left-[20px] size-[12px] top-[89px]" data-node-id="132:1292" data-name="Step">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStep1} />
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[40px] left-[25px] rounded-[1px] top-[107px] w-[2px]" data-node-id="132:1293" data-name="Line" />
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[46px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[84px] whitespace-nowrap" data-node-id="132:1294">
          Tomorrow
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[46px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[106px] whitespace-nowrap" data-node-id="132:1295">
          Your first recovery and sleep scores.
        </p>
        <div className="absolute left-[20px] size-[12px] top-[153px]" data-node-id="132:1296" data-name="Step">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStep1} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[46px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[148px] whitespace-nowrap" data-node-id="132:1297">
          After 7 nights
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[46px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[170px] whitespace-nowrap" data-node-id="132:1298">
          Scores calibrated to your own baseline.
        </p>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-center top-[696px] w-[313px]" data-node-id="132:1299">
        RYFT is not a medical device and does not replace professional medical advice.
      </p>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[762px] w-[361px]" data-node-id="132:1300" data-name="CTA">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I132:1300;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I132:1300;131:621">
            Open Today
          </p>
        </div>
      </a>
    </div>
  );
}