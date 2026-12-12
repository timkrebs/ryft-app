const assetPathPrefix = "https://www.figma.com/api/mcp/asset/7919ff0f-86d8-4cb4-9bb7-7fd98eb10d48";
const imgGroup = `${assetPathPrefix}/a75d2b01b55408df.svg`;
const imgGroup1 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;

export default function ListRow({ className }: { className?: string }) {
  return (
    <div className={className || "h-[52px] relative w-[365px]"} data-node-id="131:818" data-name="List row">
      <div className="absolute bg-[var(--pure,white)] h-[52px] left-0 overflow-clip top-0 w-[365px]" data-node-id="131:819" data-name="Row">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="131:820" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="131:821" data-name="Icon/bell">
            <div className="absolute inset-[20%_17.5%_12.5%_17.5%]" data-node-id="131:822" data-name="Group">
              <div className="absolute inset-[-5.93%_-6.15%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="131:824">
          Notifications
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="131:825" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="131:826" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[310px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="131:828">
          On
        </p>
      </div>
    </div>
  );
}