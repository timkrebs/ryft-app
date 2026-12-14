const assetPathPrefix = "https://www.figma.com/api/mcp/asset/1eb7b8bf-f664-4543-b50c-8621bd314e59";
const imgDial = `${assetPathPrefix}/8325b47dee748863.svg`;

export default function Dial({ className }: { className?: string }) {
  return (
    <div className={className || "relative size-[140px]"} data-node-id="131:881" data-name="Dial">
      <div className="absolute left-0 size-[140px] top-0" data-node-id="131:882" data-name="Dial">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDial} />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[51px] not-italic text-[36px] text-[color:var(--carbon,#151515)] top-[46px] tracking-[-1.08px] whitespace-nowrap" data-node-id="131:886">
        17
      </p>
    </div>
  );
}