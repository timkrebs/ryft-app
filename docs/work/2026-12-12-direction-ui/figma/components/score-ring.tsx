const assetPathPrefix = "https://www.figma.com/api/mcp/asset/90b73c49-c102-4014-83ac-8a77365e4a84";
const imgRing = `${assetPathPrefix}/6a33429596c425b8.svg`;

export default function ScoreRing({ className }: { className?: string }) {
  return (
    <div className={className || "relative size-[120px]"} data-node-id="131:876" data-name="Score ring">
      <div className="absolute left-0 size-[120px] top-0" data-node-id="131:877" data-name="Ring">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRing} />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[36px] text-[color:var(--carbon,#151515)] top-[36px] tracking-[-1.08px] whitespace-nowrap" data-node-id="131:880">
        82
      </p>
    </div>
  );
}