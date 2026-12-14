const assetPathPrefix = "https://www.figma.com/api/mcp/asset/76c71e16-84f4-48a3-b3c4-9678fd951c29";
const imgEmptyIcon = `${assetPathPrefix}/d04b02f37b534687.svg`;
const imgGroup = `${assetPathPrefix}/b4edafdcad4d4690.svg`;

export default function EmptyState({ className }: { className?: string }) {
  return (
    <div className={className || "bg-[var(--pure,white)] h-[250px] relative rounded-[24px] w-[365px]"} data-node-id="144:3515" data-name="Empty state">
      <div className="absolute left-[154.5px] size-[56px] top-[30px]" data-node-id="144:3516" data-name="Empty icon">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgEmptyIcon} />
      </div>
      <div className="absolute left-[170.5px] overflow-clip size-[24px] top-[46px]" data-node-id="144:3517" data-name="Icon/info">
        <div className="absolute inset-[15%]" data-node-id="144:3518" data-name="Group">
          <div className="absolute inset-[-5.36%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup} />
          </div>
        </div>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[182.5px] not-italic text-[18px] text-[color:var(--carbon,#151515)] text-center top-[100px] whitespace-nowrap" data-node-id="144:3521">
        Couldn’t load this page
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[18px] left-[182.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[128px] w-[280px]" data-node-id="144:3522">
        Something went wrong on our side. Your data is safe.
      </p>
      <div className="absolute bg-[var(--volt,#d1fa38)] h-[40px] left-[135px] overflow-clip rounded-[20px] top-[180px] w-[95px]" data-node-id="144:3524" data-name="Action Try again">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[47.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[12px] whitespace-nowrap" data-node-id="144:3523">
          Try again
        </p>
      </div>
    </div>
  );
}