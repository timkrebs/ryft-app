const assetPathPrefix = "https://www.figma.com/api/mcp/asset/12f7ed08-2b2a-4d3f-9db8-d2391e50dfe3";
const imgGroup = `${assetPathPrefix}/32206419a0425c3e.svg`;

type SelectRowProps = {
  className?: string;
  kind?: "Navigate";
  lines?: "2";
  selected?: "No";
};

function SelectRow({ className, kind = "Navigate", lines = "2", selected = "No" }: SelectRowProps) {
  return (
    <div className={className || "h-[68px] relative w-[361px]"} data-node-id="208:2022">
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[68px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="208:2023" data-name="Row">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[13px] whitespace-nowrap" data-node-id="208:2024">
          Option title
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[17px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[37px] whitespace-nowrap" data-node-id="208:2025">
          Supporting line
        </p>
        <div className="absolute left-[322px] overflow-clip size-[20px] top-[23px]" data-node-id="208:2027" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="208:2028" data-name="Group">
            <div className="absolute inset-[-6.67%_-13.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
