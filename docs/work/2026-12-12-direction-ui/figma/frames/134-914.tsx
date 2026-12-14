const assetPathPrefix = "https://www.figma.com/api/mcp/asset/b3c6fa70-277d-4a99-8ebf-964eefabbd5b";
const imgIcon = `${assetPathPrefix}/f80c4bd617d3df0c.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgGroup1 = `${assetPathPrefix}/e00607d2ab821aad.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgRing = `${assetPathPrefix}/7a7f03a98839f5bd.svg`;
const imgGroup2 = `${assetPathPrefix}/defee1850a5c6af3.svg`;
const imgGroup3 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;
const imgGroup4 = `${assetPathPrefix}/352baf132fb2728a.svg`;
const imgHitQuickAdd = `${assetPathPrefix}/80282225fa1335d1.svg`;

type TabBarProps = {
  className?: string;
  active?: "Fuel";
};

function TabBar({ className, active = "Fuel" }: TabBarProps) {
  return (
    <div className={className || "h-[62px] relative w-[363px]"} data-node-id="131:579">
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[62px] left-0 overflow-clip rounded-[31px] shadow-[0px_10px_28px_0px_#14141f24] top-0 w-[296px]" data-node-id="131:580" data-name="Tab bar">
        <div className="absolute left-[28px] size-[22px] top-[9px]" data-node-id="131:581" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[39.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:583">
          Today
        </p>
        <div className="absolute left-[100px] size-[22px] top-[9px]" data-node-id="131:584" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon1} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[111.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:587">
          Train
        </p>
        <div className="absolute bg-[#e9e9ed] h-[50px] left-[150px] rounded-[25px] top-[5px] w-[66px]" data-node-id="131:588" data-name="Active" />
        <div className="absolute left-[172px] size-[22px] top-[9px]" data-node-id="131:589" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon2} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[183.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:591">
          Fuel
        </p>
        <div className="absolute left-[244px] size-[22px] top-[9px]" data-node-id="131:592" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon3} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[255px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:594">
          Health
        </p>
      </div>
      <div className="absolute left-[307px] size-[56px] top-[3px]" data-node-id="131:595" data-name="Quick add">
        <div className="absolute inset-[-32.14%_-50%_-67.86%_-50%]">
          <img alt="" className="block max-w-none size-full" src={imgQuickAdd} />
        </div>
      </div>
      <div className="absolute left-[324px] size-[22px] top-[20px]" data-node-id="131:596" data-name="Icon">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon4} />
      </div>
    </div>
  );
}

type CircleButtonProps = {
  className?: string;
  icon?: "Back" | "Calendar";
};

function CircleButton({ className, icon = "Back" }: CircleButtonProps) {
  const isCalendar = icon === "Calendar";
  return (
    <div className={className || "relative size-[40px]"} id={isCalendar ? "node-131_659" : "node-131_632"}>
      <div className="absolute left-0 size-[40px] top-0" id={isCalendar ? "node-131_660" : "node-131_633"} data-name="Glass">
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
      {isCalendar && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:661" data-name="Icon/calendar">
          <div className="absolute inset-[15%_17.5%_17.5%_17.5%]" data-node-id="131:662" data-name="Group">
            <div className="absolute inset-[-5.93%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

export default function NutritionScore() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="134:914" data-name="Nutrition score">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="134:915" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="134:916">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="134:917" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="134:918" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <CircleButton className="absolute left-[337px] size-[40px] top-[54px]" icon="Calendar" />
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="134:936">
        Today · Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="134:937">
        Nutrition
      </p>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[150px] left-[14px] overflow-clip rounded-[24px] top-[164px] w-[365px]" data-node-id="134:938" data-name="Nutrition score">
        <div className="absolute left-[18px] size-[110px] top-[20px]" data-node-id="134:939" data-name="Ring">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgRing} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[52px] not-italic text-[36px] text-[color:var(--carbon,#151515)] text-left top-[50px] tracking-[-1.08px] whitespace-nowrap" data-node-id="134:942">
          78
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-left top-[92px] whitespace-nowrap" data-node-id="134:943">
          Good
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[150px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[28px] whitespace-nowrap" data-node-id="134:944">
          Food quality
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[331px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[28px] whitespace-nowrap" data-node-id="134:945">
          74
        </p>
        <div className="absolute h-[20px] left-[150px] top-[46px] w-[197px]" data-node-id="134:946" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[197px]" data-node-id="134:947" data-name="Track" />
          <div className="absolute bg-[var(--carbon,#151515)] h-[6px] left-0 rounded-[3px] top-[7px] w-[146px]" data-node-id="134:948" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[150px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[86px] whitespace-nowrap" data-node-id="134:949">
          Glucose impact
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[347px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-right top-[86px] whitespace-nowrap" data-node-id="134:950">
          Low
        </p>
        <div className="absolute h-[20px] left-[150px] top-[104px] w-[197px]" data-node-id="134:951" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[197px]" data-node-id="134:952" data-name="Track" />
          <div className="absolute bg-[#24a56752] h-[6px] left-0 rounded-[3px] top-[7px] w-[79px]" data-node-id="134:953" data-name="Band" />
          <div className="absolute bg-[var(--carbon,#151515)] h-[18px] left-[41px] rounded-[2px] top-px w-[4px]" data-node-id="134:954" data-name="Needle" />
        </div>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[196px] left-[14px] overflow-clip rounded-[24px] top-[324px] w-[365px]" data-node-id="134:955" data-name="Targets">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="134:956">
          Targets
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[347px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-right top-[16px] whitespace-nowrap" data-node-id="134:957">
          1,845 of 2,382 kcal
        </p>
        <div className="absolute h-[20px] left-[18px] top-[44px] w-[329px]" data-node-id="134:958" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[329px]" data-node-id="134:959" data-name="Track" />
          <div className="absolute bg-[var(--carbon,#151515)] h-[6px] left-0 rounded-[3px] top-[7px] w-[255px]" data-node-id="134:960" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[90px] whitespace-nowrap" data-node-id="134:961">
          Protein
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[84px] overflow-clip rounded-[4.5px] top-[93px] w-[176px]" data-node-id="134:962" data-name="Track">
          <div className="absolute bg-[var(--strain,#ff6334)] h-[9px] left-0 rounded-[4.5px] top-0 w-[123px]" data-node-id="134:963" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[291px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[91px] whitespace-nowrap" data-node-id="134:964">
          112 / 160 g
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[124px] whitespace-nowrap" data-node-id="134:965">
          Carbs
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[84px] overflow-clip rounded-[4.5px] top-[127px] w-[176px]" data-node-id="134:966" data-name="Track">
          <div className="absolute bg-[var(--carbon,#151515)] h-[9px] left-0 rounded-[4.5px] top-0 w-[134px]" data-node-id="134:967" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[287px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[125px] whitespace-nowrap" data-node-id="134:968">
          198 / 260 g
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[158px] whitespace-nowrap" data-node-id="134:969">
          Fat
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[84px] overflow-clip rounded-[4.5px] top-[161px] w-[176px]" data-node-id="134:970" data-name="Track">
          <div className="absolute bg-[#c9c9cf] h-[9px] left-0 rounded-[4.5px] top-0 w-[125px]" data-node-id="134:971" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[299px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[159px] whitespace-nowrap" data-node-id="134:972">
          64 / 90 g
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[118px] left-[14px] overflow-clip rounded-[24px] top-[530px] w-[365px]" data-node-id="134:973" data-name="Net energy">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="134:974">
          Net energy
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[40px] whitespace-nowrap" data-node-id="134:975">
          −537 kcal
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[347px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-right top-[46px] whitespace-nowrap" data-node-id="134:976">
          Eaten 1,845 · Used 2,382
        </p>
        <div className="absolute h-[20px] left-[18px] top-[70px] w-[329px]" data-node-id="134:977" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[329px]" data-node-id="134:978" data-name="Track" />
          <div className="absolute bg-[#24a56752] h-[6px] left-[123px] rounded-[3px] top-[7px] w-[82px]" data-node-id="134:979" data-name="Band" />
          <div className="absolute bg-[var(--carbon,#151515)] h-[18px] left-[74px] rounded-[2px] top-px w-[4px]" data-node-id="134:980" data-name="Needle" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] top-[96px] whitespace-nowrap" data-node-id="134:981">
          −1,000
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[179px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] top-[96px] whitespace-nowrap" data-node-id="134:982">
          0
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[314px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] top-[96px] whitespace-nowrap" data-node-id="134:983">
          +1,000
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[104px] left-[14px] overflow-clip rounded-[24px] top-[658px] w-[365px]" data-node-id="134:984" data-name="Shortcuts">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="134:985" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:986" data-name="Icon/book">
            <div className="absolute inset-[15%_20%_12.5%_20%]" data-node-id="134:987" data-name="Group">
              <div className="absolute inset-[-5.52%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup2} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="134:989">
          My foods
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="134:990" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:991" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[329px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-right top-[18px] whitespace-nowrap" data-node-id="134:993">
          18 foods
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[291px]" data-node-id="134:994" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="134:995" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:996" data-name="Icon/target">
            <div className="absolute inset-[15%]" data-node-id="134:997" data-name="Group">
              <div className="absolute inset-[-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="134:1000">
          Daily targets
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="134:1001" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1002" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[329px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-right top-[70px] whitespace-nowrap" data-node-id="134:1004">
          Maintain
        </p>
      </div>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1392" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1393" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1394" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1395" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1400" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}