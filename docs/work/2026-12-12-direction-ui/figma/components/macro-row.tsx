export default function MacroRow({ className }: { className?: string }) {
  return (
    <div className={className || "h-[16px] relative w-[329px]"} data-node-id="131:858" data-name="Macro row">
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-0 not-italic text-[12px] text-[color:var(--carbon,#151515)] top-0 whitespace-nowrap" data-node-id="131:859">
        Protein
      </p>
      <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[66px] overflow-clip rounded-[4.5px] top-[3px] w-[176px]" data-node-id="131:860" data-name="Track">
        <div className="absolute bg-[var(--strain,#ff6334)] h-[9px] left-0 rounded-[4.5px] top-0 w-[123px]" data-node-id="131:861" data-name="Value" />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[273px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-px whitespace-nowrap" data-node-id="131:862">
        112 / 160 g
      </p>
    </div>
  );
}