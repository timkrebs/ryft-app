export default function Ruler({ className }: { className?: string }) {
  return (
    <div className={className || "h-[20px] relative w-[329px]"} data-node-id="131:871" data-name="Ruler">
      <div className="absolute h-[20px] left-0 top-0 w-[329px]" data-node-id="131:872" data-name="Ruler">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[329px]" data-node-id="131:873" data-name="Track" />
        <div className="absolute bg-[#ff633452] h-[6px] left-[148px] rounded-[3px] top-[7px] w-[89px]" data-node-id="131:874" data-name="Band" />
        <div className="absolute bg-[var(--carbon,#151515)] h-[18px] left-[169px] rounded-[2px] top-px w-[4px]" data-node-id="131:875" data-name="Needle" />
      </div>
    </div>
  );
}