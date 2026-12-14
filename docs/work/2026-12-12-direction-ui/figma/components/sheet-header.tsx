const assetPathPrefix = "https://www.figma.com/api/mcp/asset/bae29240-d7ce-4d07-96ab-3453a27f4de6";
const imgClose = `${assetPathPrefix}/3fdf63344a964781.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;

export default function SheetHeader({ className }: { className?: string }) {
  return (
    <div className={className || "h-[76px] relative w-[393px]"} data-node-id="131:910" data-name="Sheet header">
      <div className="absolute bg-[#1515152e] h-[5px] left-[178.5px] rounded-[2.5px] top-[8px] w-[36px]" data-node-id="131:911" data-name="Grabber" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[24px] text-[color:var(--carbon,#151515)] top-[28px] tracking-[-0.36px] whitespace-nowrap" data-node-id="131:912">
        Select activity
      </p>
      <div className="absolute left-[335px] size-[36px] top-[28px]" data-node-id="131:913" data-name="Close">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgClose} />
      </div>
      <div className="absolute left-[343px] overflow-clip size-[20px] top-[36px]" data-node-id="131:914" data-name="Icon/x">
        <div className="absolute inset-1/4" data-node-id="131:915" data-name="Group">
          <div className="absolute inset-[-8%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup} />
          </div>
        </div>
      </div>
    </div>
  );
}