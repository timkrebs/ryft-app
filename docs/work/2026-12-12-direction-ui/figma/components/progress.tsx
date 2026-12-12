type ProgressProps = {
  className?: string;
  step?: "1" | "2" | "3" | "4" | "5" | "6";
};

export default function Progress({ className, step = "1" }: ProgressProps) {
  const is2 = step === "2";
  const is3 = step === "3";
  const is4 = step === "4";
  const is5 = step === "5";
  const is6 = step === "6";
  return (
    <div className={className || "h-[4px] relative w-[164px]"} id={is6 ? "node-131_715" : is5 ? "node-131_708" : is4 ? "node-131_701" : is3 ? "node-131_694" : is2 ? "node-131_687" : "node-131_680"}>
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-0 rounded-[2px] top-0 w-[24px]" id={is6 ? "node-131_716" : is5 ? "node-131_709" : is4 ? "node-131_702" : is3 ? "node-131_695" : is2 ? "node-131_688" : "node-131_681"} data-name="Tick" />
      <div className={`absolute h-[4px] left-[28px] rounded-[2px] top-0 w-[24px] ${["2", "3", "4", "5", "6"].includes(step) ? "bg-[var(--carbon,#151515)]" : "bg-[var(--hairline,#e4e4e8)]"}`} id={is6 ? "node-131_717" : is5 ? "node-131_710" : is4 ? "node-131_703" : is3 ? "node-131_696" : is2 ? "node-131_689" : "node-131_682"} data-name="Tick" />
      <div className={`absolute h-[4px] left-[56px] rounded-[2px] top-0 w-[24px] ${["3", "4", "5", "6"].includes(step) ? "bg-[var(--carbon,#151515)]" : "bg-[var(--hairline,#e4e4e8)]"}`} id={is6 ? "node-131_718" : is5 ? "node-131_711" : is4 ? "node-131_704" : is3 ? "node-131_697" : is2 ? "node-131_690" : "node-131_683"} data-name="Tick" />
      <div className={`absolute h-[4px] left-[84px] rounded-[2px] top-0 w-[24px] ${["4", "5", "6"].includes(step) ? "bg-[var(--carbon,#151515)]" : "bg-[var(--hairline,#e4e4e8)]"}`} id={is6 ? "node-131_719" : is5 ? "node-131_712" : is4 ? "node-131_705" : is3 ? "node-131_698" : is2 ? "node-131_691" : "node-131_684"} data-name="Tick" />
      <div className={`absolute h-[4px] left-[112px] rounded-[2px] top-0 w-[24px] ${["5", "6"].includes(step) ? "bg-[var(--carbon,#151515)]" : "bg-[var(--hairline,#e4e4e8)]"}`} id={is6 ? "node-131_720" : is5 ? "node-131_713" : is4 ? "node-131_706" : is3 ? "node-131_699" : is2 ? "node-131_692" : "node-131_685"} data-name="Tick" />
      <div className={`absolute h-[4px] left-[140px] rounded-[2px] top-0 w-[24px] ${is6 ? "bg-[var(--carbon,#151515)]" : "bg-[var(--hairline,#e4e4e8)]"}`} id={is6 ? "node-131_721" : is5 ? "node-131_714" : is4 ? "node-131_707" : is3 ? "node-131_700" : is2 ? "node-131_693" : "node-131_686"} data-name="Tick" />
    </div>
  );
}