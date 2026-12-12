const assetPathPrefix = "https://www.figma.com/api/mcp/asset/22161f6e-4431-42ab-8a9f-6c739ee257e7";
const imgGroup = `${assetPathPrefix}/4daa5043e72690cf.svg`;
const imgGroup1 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;

export default function ListRowTwoLines({ className }: { className?: string }) {
  return (
    <div className={className || "h-[60px] relative w-[365px]"} data-node-id="131:829" data-name="List row/Two lines">
      <div className="absolute bg-[var(--pure,white)] h-[60px] left-0 overflow-clip top-0 w-[365px]" data-node-id="131:830" data-name="Row">
        <div className="absolute bg-[#24a56724] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[14px]" data-node-id="131:831" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="131:832" data-name="Icon/watch">
            <div className="absolute inset-[12.5%_27.5%]" data-node-id="131:833" data-name="Group">
              <div className="absolute inset-[-5.33%_-8.89%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="131:836">
          Devices and sync
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="131:837">
          Last sync 07:12
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[22px]" data-node-id="131:838" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="131:839" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}