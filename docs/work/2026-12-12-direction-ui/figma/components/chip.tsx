const assetPathPrefix = "https://www.figma.com/api/mcp/asset/7205f79f-f1e9-417d-b3fd-d2413bd52bef";
const imgDot = `${assetPathPrefix}/d6e05d93c0868b6c.svg`;

type ChipProps = {
  className?: string;
  state?: "Default" | "Active" | "Dot";
};

export default function Chip({ className, state = "Default" }: ChipProps) {
  const isActive = state === "Active";
  const isDot = state === "Dot";
  return (
    <div className={className || `h-[32px] relative ${isDot ? "w-[72px]" : "w-[62px]"}`} id={isDot ? "node-131_793" : isActive ? "node-131_790" : "node-131_787"}>
      <div className={`absolute h-[32px] left-0 overflow-clip rounded-[16px] top-0 ${isDot ? "bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid w-[72px]" : isActive ? "bg-[var(--carbon,#151515)] w-[62px]" : "bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid w-[62px]"}`} id={isDot ? "node-131_794" : isActive ? "node-131_791" : "node-131_788"} data-name="Chip Label">
        {["Default", "Active"].includes(state) && (
          <p className={`[word-break:break-word] absolute font-["Inter:Medium"] font-medium leading-[normal] not-italic text-[13px] whitespace-nowrap ${isActive ? "left-[14px] text-[color:var(--pure,white)] top-[8px]" : "left-[13px] text-[color:var(--carbon,#151515)] top-[7px]"}`} id={isActive ? "node-131_792" : "node-131_789"}>
            Label
          </p>
        )}
        {isDot && (
          <>
            <div className="absolute left-[11px] size-[6px] top-[12px]" data-node-id="131:795" data-name="Dot">
              <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot} />
            </div>
            <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[23px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[7px] whitespace-nowrap" data-node-id="131:796">
              Label
            </p>
          </>
        )}
      </div>
    </div>
  );
}