const assetPathPrefix = "https://www.figma.com/api/mcp/asset/dd716c3d-9b44-433c-8c3b-bf390fcafdce";
const imgGroup = `${assetPathPrefix}/e4e05d2cfa55f3cb.svg`;
const imgGroup1 = `${assetPathPrefix}/9e759db23d710c5d.svg`;

export default function Banner({ className }: { className?: string }) {
  return (
    <div className={className || "h-[58px] relative w-[365px]"} data-node-id="131:807" data-name="Banner">
      <div className="absolute bg-[var(--pure,white)] h-[58px] left-0 overflow-clip rounded-[20px] top-0 w-[365px]" data-node-id="131:808" data-name="Banner">
        <div className="absolute bg-[#7862e929] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="131:809" data-name="Icon tile">
          <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="131:810" data-name="Icon/moon">
            <div className="absolute inset-[20%_20%_15.46%_15.46%]" data-node-id="131:811" data-name="Group">
              <div className="absolute inset-[-6.2%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="131:813">
          Bed by 22:50
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[31px] whitespace-nowrap" data-node-id="131:814">
          Recommended for a 07:10 wake-up.
        </p>
        <div className="absolute left-[335px] overflow-clip size-[20px] top-[19px]" data-node-id="131:815" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="131:816" data-name="Group">
            <div className="absolute inset-[-6.67%_-13.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}