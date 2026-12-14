const assetPathPrefix = "https://www.figma.com/api/mcp/asset/5502eb9f-a745-4321-a622-93333df6a024";
const imgMark = `${assetPathPrefix}/99e561ea0cacf3ae.svg`;
const imgMark1 = `${assetPathPrefix}/94221c80cb3c204a.svg`;
const imgGroup = `${assetPathPrefix}/0dc6409514044605.svg`;

type SelectRowProps = {
  className?: string;
  kind?: "Radio" | "Check";
  lines?: "1" | "2";
  selected?: boolean;
};

export default function SelectRow({ className, kind = "Radio", lines = "1", selected = false }: SelectRowProps) {
  const is2 = lines === "2";
  const isCheckAndNotSelectedAnd1 = kind === "Check" && !selected && lines === "1";
  const isCheckAndNotSelectedAnd2 = kind === "Check" && !selected && lines === "2";
  const isCheckAndSelectedAnd1 = kind === "Check" && selected && lines === "1";
  const isCheckAndSelectedAnd2 = kind === "Check" && selected && lines === "2";
  const isNotSelectedAnd2 = !selected && lines === "2";
  const isRadioAndNotSelectedAnd2 = kind === "Radio" && !selected && lines === "2";
  const isRadioAndSelectedAnd1 = kind === "Radio" && selected && lines === "1";
  const isRadioAndSelectedAnd2 = kind === "Radio" && selected && lines === "2";
  const isSelectedAnd1 = selected && lines === "1";
  const isSelectedAnd2 = selected && lines === "2";
  return (
    <div className={className || `relative w-[361px] ${is2 ? "h-[68px]" : "h-[56px]"}`} id={isCheckAndSelectedAnd2 ? "node-131_772" : isCheckAndSelectedAnd1 ? "node-131_765" : isCheckAndNotSelectedAnd2 ? "node-131_760" : isCheckAndNotSelectedAnd1 ? "node-131_756" : isRadioAndSelectedAnd2 ? "node-131_748" : isRadioAndSelectedAnd1 ? "node-131_741" : isRadioAndNotSelectedAnd2 ? "node-131_736" : "node-131_732"}>
      <div className={`absolute bg-[var(--pure,white)] border-solid left-0 overflow-clip rounded-[20px] top-0 w-[361px] ${isSelectedAnd2 ? "border-[1.5px] border-[var(--carbon,#151515)] h-[68px]" : isSelectedAnd1 ? "border-[1.5px] border-[var(--carbon,#151515)] h-[56px]" : isNotSelectedAnd2 ? "border border-[var(--hairline,#e4e4e8)] h-[68px]" : "border border-[var(--hairline,#e4e4e8)] h-[56px]"}`} id={isCheckAndSelectedAnd2 ? "node-131_773" : isCheckAndSelectedAnd1 ? "node-131_766" : isCheckAndNotSelectedAnd2 ? "node-131_761" : isCheckAndNotSelectedAnd1 ? "node-131_757" : isRadioAndSelectedAnd2 ? "node-131_749" : isRadioAndSelectedAnd1 ? "node-131_742" : isRadioAndNotSelectedAnd2 ? "node-131_737" : "node-131_733"} data-name="Row">
        <p className={`[word-break:break-word] absolute font-["Inter:Semi_Bold"] font-semibold leading-[normal] not-italic text-[16px] text-[color:var(--carbon,#151515)] whitespace-nowrap ${isSelectedAnd2 ? "left-[16.5px] top-[12.5px]" : isSelectedAnd1 ? "left-[16.5px] top-[16.5px]" : isNotSelectedAnd2 ? "left-[17px] top-[13px]" : "left-[17px] top-[17px]"}`} id={isCheckAndSelectedAnd2 ? "node-131_774" : isCheckAndSelectedAnd1 ? "node-131_767" : isCheckAndNotSelectedAnd2 ? "node-131_762" : isCheckAndNotSelectedAnd1 ? "node-131_758" : isRadioAndSelectedAnd2 ? "node-131_750" : isRadioAndSelectedAnd1 ? "node-131_743" : isRadioAndNotSelectedAnd2 ? "node-131_738" : "node-131_734"}>
          Option title
        </p>
        {lines === "1" && (
          <div className={`absolute size-[24px] ${isCheckAndSelectedAnd1 ? "bg-[var(--carbon,#151515)] left-[317.5px] rounded-[7px] top-[14.5px]" : isCheckAndNotSelectedAnd1 ? "border-[#c9c9cf] border-[1.5px] border-solid left-[318px] rounded-[7px] top-[15px]" : isRadioAndSelectedAnd1 ? "left-[317.5px] top-[14.5px]" : "left-[318px] top-[15px]"}`} id={isCheckAndSelectedAnd1 ? "node-131_768" : isCheckAndNotSelectedAnd1 ? "node-131_759" : isRadioAndSelectedAnd1 ? "node-131_744" : "node-131_735"} data-name="Mark">
            {kind === "Radio" && lines === "1" && <img alt="" className="absolute block inset-0 max-w-none size-full" src={isRadioAndSelectedAnd1 ? imgMark1 : imgMark} />}
          </div>
        )}
        {is2 && (
          <>
            <p className={`[word-break:break-word] absolute font-["Inter:Regular"] font-normal leading-[normal] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] whitespace-nowrap ${isSelectedAnd2 ? "left-[16.5px] top-[36.5px]" : "left-[17px] top-[37px]"}`} id={isCheckAndSelectedAnd2 ? "node-131_775" : isCheckAndNotSelectedAnd2 ? "node-131_763" : isRadioAndSelectedAnd2 ? "node-131_751" : "node-131_739"}>
              Supporting line
            </p>
            <div className={`absolute size-[24px] ${isCheckAndSelectedAnd2 ? "bg-[var(--carbon,#151515)] left-[317.5px] rounded-[7px] top-[20.5px]" : isCheckAndNotSelectedAnd2 ? "border-[#c9c9cf] border-[1.5px] border-solid left-[318px] rounded-[7px] top-[21px]" : isRadioAndSelectedAnd2 ? "left-[317.5px] top-[20.5px]" : "left-[318px] top-[21px]"}`} id={isCheckAndSelectedAnd2 ? "node-131_776" : isCheckAndNotSelectedAnd2 ? "node-131_764" : isRadioAndSelectedAnd2 ? "node-131_752" : "node-131_740"} data-name="Mark">
              {kind === "Radio" && lines === "2" && <img alt="" className="absolute block inset-0 max-w-none size-full" src={isRadioAndSelectedAnd2 ? imgMark1 : imgMark} />}
            </div>
          </>
        )}
        {selected && (
          <div className={`absolute left-[321.5px] overflow-clip size-[16px] ${isSelectedAnd2 ? "top-[24.5px]" : "top-[18.5px]"}`} id={isCheckAndSelectedAnd2 ? "node-131_777" : isCheckAndSelectedAnd1 ? "node-131_769" : isRadioAndSelectedAnd2 ? "node-131_753" : "node-131_745"} data-name="Icon/check">
            <div className="absolute inset-[27.5%_20%]" id={isCheckAndSelectedAnd2 ? "node-131_778" : isCheckAndSelectedAnd1 ? "node-131_770" : isRadioAndSelectedAnd2 ? "node-131_754" : "node-131_746"} data-name="Group">
              <div className="absolute inset-[-12.22%_-9.17%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        )}
      </div>
    </div>
  );
}