const assetPathPrefix = "https://www.figma.com/api/mcp/asset/803b4db9-8d76-48ee-a209-81bbb5429e07";
const imgGroup = `${assetPathPrefix}/32206419a0425c3e.svg`;

type SelectRowProps = {
  className?: string;
  kind?: "Navigate";
  lines?: "1";
  selected?: "No";
};

function SelectRow({ className, kind = "Navigate", lines = "1", selected = "No" }: SelectRowProps) {
  return (
    <div className={className || "h-[56px] relative w-[361px]"} data-node-id="208:2015">
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[20px] top-0 w-[361px]" data-node-id="208:2016" data-name="Row">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="208:2017">
          Option title
        </p>
        <div className="absolute left-[322px] overflow-clip size-[20px] top-[17px]" data-node-id="208:2019" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="208:2020" data-name="Group">
            <div className="absolute inset-[-6.67%_-13.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
