const assetPathPrefix = "https://www.figma.com/api/mcp/asset/3cecab34-7453-4d85-bc8d-c68608b6102d";
const imgState = `${assetPathPrefix}/d3e55a4acb353dec.svg`;

export default function WeekDay({ className }: { className?: string }) {
  return (
    <div className={className || "h-[68px] relative w-[46px]"} data-node-id="131:904" data-name="Week day">
      <div className="absolute bg-[var(--pure,white)] h-[68px] left-0 overflow-clip rounded-[16px] top-0 w-[46px]" data-node-id="131:905" data-name="Day">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[19px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[8px] whitespace-nowrap" data-node-id="131:906">
          S
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[15px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[24px] whitespace-nowrap" data-node-id="131:907">
          12
        </p>
        <div className="absolute left-[19px] size-[8px] top-[50px]" data-node-id="131:908" data-name="State">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgState} />
        </div>
      </div>
    </div>
  );
}