export default function Notification({ className }: { className?: string }) {
  return (
    <div className={className || "h-[64px] relative w-[329px]"} data-node-id="131:863" data-name="Notification">
      <div className="absolute bg-[#ffffffe6] h-[64px] left-0 overflow-clip rounded-[20px] shadow-[0px_6px_18px_0px_#14141f1a] top-0 w-[329px]" data-node-id="131:864" data-name="Notification">
        <div className="absolute bg-[var(--carbon,#151515)] left-[12px] overflow-clip rounded-[9px] size-[36px] top-[14px]" data-node-id="131:865" data-name="App icon">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[13px] not-italic text-[15px] text-[color:var(--volt,#d1fa38)] top-[8px] whitespace-nowrap" data-node-id="131:866">
            R
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[58px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[13px] whitespace-nowrap" data-node-id="131:867">
          Recovery is ready
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="131:868">
          82 % · a good day for a hard session.
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[317px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[14px] whitespace-nowrap" data-node-id="131:869">
          now
        </p>
      </div>
    </div>
  );
}