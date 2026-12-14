const assetPathPrefix = "https://www.figma.com/api/mcp/asset/6b8e8dd1-5c0f-48f4-9215-d4885e7000c8";
const imgDot = `${assetPathPrefix}/3f578e877e787c00.svg`;

export default function StageRow({ className }: { className?: string }) {
  return (
    <div className={className || "h-[16px] relative w-[329px]"} data-node-id="131:851" data-name="Stage row">
      <div className="absolute left-0 size-[8px] top-[4px]" data-node-id="131:852" data-name="Dot">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot} />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-0 whitespace-nowrap" data-node-id="131:853">
        REM
      </p>
      <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-[74px] overflow-clip rounded-[3px] top-[5px] w-[150px]" data-node-id="131:854" data-name="Track">
        <div className="absolute bg-[var(--sleep,#7862e9)] h-[6px] left-0 rounded-[3px] top-0 w-[69px]" data-node-id="131:855" data-name="Value" />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[245px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-0 whitespace-nowrap" data-node-id="131:856">
        1h 44m
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[304px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-0 whitespace-nowrap" data-node-id="131:857">
        23%
      </p>
    </div>
  );
}