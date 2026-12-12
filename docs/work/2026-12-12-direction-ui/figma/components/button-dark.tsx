export default function ButtonDark({ className }: { className?: string }) {
  return (
    <div className={className || "h-[56px] relative w-[361px]"} data-node-id="131:625" data-name="Button/Dark">
      <div className="absolute bg-[var(--carbon,#151515)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="131:626" data-name="Button">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--pure,white)] text-center top-[19px] w-[361px]" data-node-id="131:627">
          Sign in with Apple
        </p>
      </div>
    </div>
  );
}