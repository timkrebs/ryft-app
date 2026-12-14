const assetPathPrefix = "https://www.figma.com/api/mcp/asset/961539f5-113e-4a8f-a961-7a2fe250e254";
const imgTrend = `${assetPathPrefix}/2a7c11c71ab2e789.svg`;

export default function Trend({ className }: { className?: string }) {
  return (
    <div className={className || "h-[30px] relative w-[124px]"} data-node-id="131:887" data-name="Trend">
      <div className="absolute h-[30px] left-0 top-0 w-[124px]" data-node-id="131:888" data-name="Trend">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgTrend} />
      </div>
    </div>
  );
}