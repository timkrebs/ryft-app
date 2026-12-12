export default function ButtonPrimary({ className }: { className?: string }) {
  return (
    <div className={className || "h-[56px] relative w-[361px]"} data-node-id="131:619" data-name="Button/Primary">
      <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="131:620" data-name="Button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="131:621">
          Continue
        </p>
      </div>
    </div>
  );
}