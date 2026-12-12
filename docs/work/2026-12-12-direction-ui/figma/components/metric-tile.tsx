const assetPathPrefix = "https://www.figma.com/api/mcp/asset/a3f98a6e-1dbb-4ecb-abbb-ba3d98ab2f02";
const imgGroup = `${assetPathPrefix}/8ab359fe69afbbe5.svg`;

export default function MetricTile({ className }: { className?: string }) {
  return (
    <div className={className || "h-[76px] relative w-[178px]"} data-node-id="131:841" data-name="Metric tile">
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-0 overflow-clip rounded-[24px] top-0 w-[178px]" data-node-id="131:842" data-name="Efficiency">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="131:843" data-name="Icon/gauge">
          <div className="absolute inset-[16.97%_15%_30%_15%]" data-node-id="131:844" data-name="Group">
            <div className="absolute inset-[-7.54%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="131:847">
          Efficiency
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="131:848">
          97
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[39px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="131:849">
          %
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[107px] not-italic text-[11px] text-[color:var(--recovery,#24a567)] top-[46px] whitespace-nowrap" data-node-id="131:850">
          +2% vs. 7d
        </p>
      </div>
    </div>
  );
}