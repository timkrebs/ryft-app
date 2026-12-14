export default function Segmented({ className }: { className?: string }) {
  return (
    <div className={className || "h-[36px] relative w-[361px]"} data-node-id="131:799" data-name="Segmented">
      <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[36px] left-0 overflow-clip rounded-[18px] top-0 w-[361px]" data-node-id="131:800" data-name="Segmented">
        <div className="absolute bg-[var(--pure,white)] h-[30px] left-[3px] rounded-[15px] shadow-[0px_1px_4px_0px_#14141f1a] top-[3px] w-[177.5px]" data-node-id="131:801" data-name="Active" />
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[47px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[10px] whitespace-nowrap" data-node-id="131:802">
          Muscular load
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[214px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[10px] whitespace-nowrap" data-node-id="131:803">
          Muscle freshness
        </p>
      </div>
    </div>
  );
}