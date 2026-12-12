const assetPathPrefix = "https://www.figma.com/api/mcp/asset/430652cf-0b35-4ea1-b9f2-fe323b4e069c";
const imgIcon = `${assetPathPrefix}/458e8711a51e9b49.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgIcon5 = `${assetPathPrefix}/f80c4bd617d3df0c.svg`;

type TabBarProps = {
  className?: string;
  active?: "Today" | "Train" | "Fuel" | "Health";
};

export default function TabBar({ className, active = "Today" }: TabBarProps) {
  const isFuel = active === "Fuel";
  const isFuelOrHealth = ["Fuel", "Health"].includes(active);
  const isHealth = active === "Health";
  const isToday = active === "Today";
  const isTodayOrFuel = ["Today", "Fuel"].includes(active);
  const isTrain = active === "Train";
  const isTrainOrFuelOrHealth = ["Train", "Fuel", "Health"].includes(active);
  const isTrainOrHealth = ["Train", "Health"].includes(active);
  return (
    <div className={className || "h-[62px] relative w-[363px]"} id={isHealth ? "node-131_598" : isFuel ? "node-131_579" : isTrain ? "node-131_560" : "node-131_541"}>
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[62px] left-0 overflow-clip rounded-[31px] shadow-[0px_10px_28px_0px_#14141f24] top-0 w-[296px]" id={isHealth ? "node-131_599" : isFuel ? "node-131_580" : isTrain ? "node-131_561" : "node-131_542"} data-name="Tab bar">
        {isTrainOrFuelOrHealth && (
          <>
            <div className="absolute left-[28px] size-[22px] top-[9px]" id={isHealth ? "node-131_600" : isFuel ? "node-131_581" : "node-131_562"} data-name="Icon">
              <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon5} />
            </div>
            <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[39.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" id={isHealth ? "node-131_602" : isFuel ? "node-131_583" : "node-131_564"}>
              Today
            </p>
          </>
        )}
        {["Today", "Train"].includes(active) && <div className={`absolute bg-[#e9e9ed] h-[50px] rounded-[25px] top-[5px] w-[66px] ${isTrain ? "left-[78px]" : "left-[6px]"}`} id={isTrain ? "node-131_565" : "node-131_543"} data-name="Active" />}
        {isTrainOrFuelOrHealth && (
          <>
            <div className="absolute left-[100px] size-[22px] top-[9px]" id={isHealth ? "node-131_603" : isFuel ? "node-131_584" : "node-131_566"} data-name="Icon">
              <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon1} />
            </div>
            <p className={`-translate-x-1/2 [word-break:break-word] absolute leading-[normal] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap ${isFuelOrHealth ? 'font-["Inter:Medium"] font-medium left-[111.5px]' : 'font-["Inter:Semi_Bold"] font-semibold left-[111px]'}`} id={isHealth ? "node-131_606" : isFuel ? "node-131_587" : "node-131_569"}>
              Train
            </p>
          </>
        )}
        {isTrainOrHealth && (
          <>
            <div className="absolute left-[172px] size-[22px] top-[9px]" id={isHealth ? "node-131_607" : "node-131_570"} data-name="Icon">
              <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon2} />
            </div>
            <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[183px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" id={isHealth ? "node-131_609" : "node-131_572"}>
              Fuel
            </p>
          </>
        )}
        {isFuelOrHealth && <div className={`absolute bg-[#e9e9ed] h-[50px] rounded-[25px] top-[5px] w-[66px] ${isHealth ? "left-[222px]" : "left-[150px]"}`} id={isHealth ? "node-131_610" : "node-131_588"} data-name="Active" />}
        {isTrainOrHealth && (
          <>
            <div className="absolute left-[244px] size-[22px] top-[9px]" id={isHealth ? "node-131_611" : "node-131_573"} data-name="Icon">
              <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon3} />
            </div>
            <p className={`-translate-x-1/2 [word-break:break-word] absolute leading-[normal] left-[255px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap ${isHealth ? 'font-["Inter:Semi_Bold"] font-semibold' : 'font-["Inter:Medium"] font-medium'}`} id={isHealth ? "node-131_613" : "node-131_575"}>
              Health
            </p>
          </>
        )}
        {isToday && (
          <>
            <div className="absolute left-[28px] size-[22px] top-[9px]" data-node-id="131:544" data-name="Icon">
              <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon} />
            </div>
            <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[39px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:546">
              Today
            </p>
            <div className="absolute left-[100px] size-[22px] top-[9px]" data-node-id="131:547" data-name="Icon">
              <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon1} />
            </div>
            <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[111.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:550">
              Train
            </p>
          </>
        )}
        {isTodayOrFuel && (
          <>
            <div className="absolute left-[172px] size-[22px] top-[9px]" id={isFuel ? "node-131_589" : "node-131_551"} data-name="Icon">
              <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon2} />
            </div>
            <p className={`-translate-x-1/2 [word-break:break-word] absolute leading-[normal] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap ${isFuel ? 'font-["Inter:Semi_Bold"] font-semibold left-[183.5px]' : 'font-["Inter:Medium"] font-medium left-[183px]'}`} id={isFuel ? "node-131_591" : "node-131_553"}>
              Fuel
            </p>
            <div className="absolute left-[244px] size-[22px] top-[9px]" id={isFuel ? "node-131_592" : "node-131_554"} data-name="Icon">
              <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon3} />
            </div>
            <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[255px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" id={isFuel ? "node-131_594" : "node-131_556"}>
              Health
            </p>
          </>
        )}
      </div>
      <div className="absolute left-[307px] size-[56px] top-[3px]" id={isHealth ? "node-131_614" : isFuel ? "node-131_595" : isTrain ? "node-131_576" : "node-131_557"} data-name="Quick add">
        <div className="absolute inset-[-32.14%_-50%_-67.86%_-50%]">
          <img alt="" className="block max-w-none size-full" src={imgQuickAdd} />
        </div>
      </div>
      <div className="absolute left-[324px] size-[22px] top-[20px]" id={isHealth ? "node-131_615" : isFuel ? "node-131_596" : isTrain ? "node-131_577" : "node-131_558"} data-name="Icon">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon4} />
      </div>
    </div>
  );
}