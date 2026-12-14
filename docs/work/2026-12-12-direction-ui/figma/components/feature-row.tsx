const assetPathPrefix = "https://www.figma.com/api/mcp/asset/24205487-0bdd-4a2c-97da-6a3eda634923";
const imgGroup = `${assetPathPrefix}/43a73f5946e31862.svg`;

export default function FeatureRow({ className }: { className?: string }) {
  return (
    <div className={className || "bg-[var(--pure,white)] content-stretch flex gap-[12px] h-[76px] items-center overflow-clip pl-[14px] pr-[16px] relative w-[361px]"} data-node-id="157:1780" data-name="Feature row">
      <div className="bg-[var(--cloud,#f2f2f4)] overflow-clip relative rounded-[20px] shrink-0 size-[40px]" data-node-id="157:1772" data-name="Icon tile">
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="157:1773" data-name="Icon/sparkle">
          <div className="absolute inset-[15%_12.5%_17.5%_17.5%]" data-node-id="157:1774" data-name="Group">
            <div className="absolute inset-[-5.93%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
      </div>
      <div className="[word-break:break-word] content-stretch flex flex-[1_0_0] flex-col gap-[3px] items-start min-w-px not-italic relative" data-node-id="157:1777" data-name="Text">
        <p className="font-['Inter:Semi_Bold'] font-semibold leading-[normal] relative shrink-0 text-[15px] text-[color:var(--carbon,#151515)] w-full" data-node-id="157:1778">
          A lighter design
        </p>
        <p className="font-['Inter:Regular'] font-normal leading-[18px] relative shrink-0 text-[13px] text-[color:var(--muted,#6c6c73)] w-full" data-node-id="157:1779">
          Cards, type and colour reworked.
        </p>
      </div>
    </div>
  );
}