export default function ButtonSecondary({ className }: { className?: string }) {
  return (
    <div className={className || "h-[56px] relative w-[361px]"} data-node-id="131:622" data-name="Button/Secondary">
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="131:623" data-name="Button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[179.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[18px] w-[361px]" data-node-id="131:624">
          Connect another device
        </p>
      </div>
    </div>
  );
}