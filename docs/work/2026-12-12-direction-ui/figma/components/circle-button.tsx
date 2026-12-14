const assetPathPrefix = "https://www.figma.com/api/mcp/asset/602637fe-a573-4abf-a07b-dfdf7996c719";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgGroup1 = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgGroup2 = `${assetPathPrefix}/ba4f0f73069a6f5a.svg`;
const imgGroup3 = `${assetPathPrefix}/02d91a7831fca04d.svg`;
const imgGroup4 = `${assetPathPrefix}/d4d345264c9ad54b.svg`;
const imgGroup5 = `${assetPathPrefix}/e00607d2ab821aad.svg`;
const imgGroup6 = `${assetPathPrefix}/66bc3ed41074ff9b.svg`;
const imgGroup7 = `${assetPathPrefix}/74b2bc5729a6f869.svg`;

type CircleButtonProps = {
  className?: string;
  icon?: "Back" | "Close" | "More" | "Plus" | "Share" | "Calendar" | "Info" | "Settings";
};

export default function CircleButton({ className, icon = "Back" }: CircleButtonProps) {
  const isCalendar = icon === "Calendar";
  const isClose = icon === "Close";
  const isInfo = icon === "Info";
  const isMore = icon === "More";
  const isPlus = icon === "Plus";
  const isSettings = icon === "Settings";
  const isShare = icon === "Share";
  return (
    <div className={className || "relative size-[40px]"} id={isSettings ? "node-131_671" : isInfo ? "node-131_665" : isCalendar ? "node-131_659" : isShare ? "node-131_654" : isPlus ? "node-131_649" : isMore ? "node-131_642" : isClose ? "node-131_637" : "node-131_632"}>
      <div className="absolute left-0 size-[40px] top-0" id={isSettings ? "node-131_672" : isInfo ? "node-131_666" : isCalendar ? "node-131_660" : isShare ? "node-131_655" : isPlus ? "node-131_650" : isMore ? "node-131_643" : isClose ? "node-131_638" : "node-131_633"} data-name="Glass">
        <div className="absolute inset-[-40%_-60%_-80%_-60%]">
          <img alt="" className="block max-w-none size-full" src={imgGlass} />
        </div>
      </div>
      {icon === "Back" && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:634" data-name="Icon/left">
          <div className="absolute inset-[20%_40%_20%_30%]" data-node-id="131:635" data-name="Group">
            <div className="absolute inset-[-6.67%_-13.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
      )}
      {isClose && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:639" data-name="Icon/x">
          <div className="absolute inset-1/4" data-node-id="131:640" data-name="Group">
            <div className="absolute inset-[-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      )}
      {isMore && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:644" data-name="Icon/more">
          <div className="absolute inset-[47%_22%]" data-node-id="131:645" data-name="Group">
            <div className="absolute inset-[-66.67%_-7.14%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      )}
      {isPlus && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:651" data-name="Icon/plus">
          <div className="absolute inset-[20%]" data-node-id="131:652" data-name="Group">
            <div className="absolute inset-[-6.67%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
      )}
      {isShare && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:656" data-name="Icon/share">
          <div className="absolute bottom-[15%] left-1/4 right-1/4 top-[12.5%]" data-node-id="131:657" data-name="Group">
            <div className="absolute inset-[-5.52%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup4} />
            </div>
          </div>
        </div>
      )}
      {isCalendar && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:661" data-name="Icon/calendar">
          <div className="absolute inset-[15%_17.5%_17.5%_17.5%]" data-node-id="131:662" data-name="Group">
            <div className="absolute inset-[-5.93%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup5} />
            </div>
          </div>
        </div>
      )}
      {isInfo && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:667" data-name="Icon/info">
          <div className="absolute inset-[15%]" data-node-id="131:668" data-name="Group">
            <div className="absolute inset-[-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup6} />
            </div>
          </div>
        </div>
      )}
      {isSettings && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:673" data-name="Icon/sliders">
          <div className="absolute inset-[20%]" data-node-id="131:674" data-name="Group">
            <div className="absolute inset-[-6.67%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup7} />
            </div>
          </div>
        </div>
      )}
    </div>
  );
}