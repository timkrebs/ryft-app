export default function InputField({ className }: { className?: string }) {
  return (
    <div className={className || "h-[60px] relative w-[361px]"} data-node-id="131:782" data-name="Input field">
      <div className="[word-break:break-word] absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[60px] leading-[normal] left-0 not-italic overflow-clip rounded-[18px] top-0 w-[361px] whitespace-nowrap" data-node-id="131:783" data-name="Field">
        <p className="absolute font-['Inter:Medium'] font-medium left-[17px] text-[11px] text-[color:var(--muted,#6c6c73)] top-[9px]" data-node-id="131:784">
          Label
        </p>
        <p className="absolute font-['Inter:Semi_Bold'] font-semibold left-[17px] text-[16px] text-[color:var(--carbon,#151515)] top-[27px]" data-node-id="131:785">
          Value
        </p>
      </div>
    </div>
  );
}