const assetPathPrefix = "https://www.figma.com/api/mcp/asset/25a8465f-4c0e-4394-9c16-97d481c5e9a7";
const imgIcon = `${assetPathPrefix}/f80c4bd617d3df0c.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgGroup1 = `${assetPathPrefix}/66bc3ed41074ff9b.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup2 = `${assetPathPrefix}/17be43c2397c4110.svg`;
const imgGroup3 = `${assetPathPrefix}/6e6407997285c588.svg`;
const imgGroup4 = `${assetPathPrefix}/eae297460834495e.svg`;
const imgGroup5 = `${assetPathPrefix}/6e8cefd6df2fc20f.svg`;
const imgGroup6 = `${assetPathPrefix}/41a462519ce2ea10.svg`;
const imgGroup7 = `${assetPathPrefix}/d5fca906d48e6d23.svg`;
const imgGroup8 = `${assetPathPrefix}/88e46e0763aac37c.svg`;
const imgStateDot = `${assetPathPrefix}/d6e05d93c0868b6c.svg`;
const imgGroup9 = `${assetPathPrefix}/d3a549b8dbb4b66a.svg`;
const imgGroup10 = `${assetPathPrefix}/2ebf9737664b0668.svg`;
const imgGroup11 = `${assetPathPrefix}/ffc16317d9b8629a.svg`;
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
  icon?: "Back" | "Info";
};

function CircleButton({ className, icon = "Back" }: CircleButtonProps) {
  const isInfo = icon === "Info";
  return (
    <div className={className || "relative size-[40px]"} id={isInfo ? "node-131_665" : "node-131_632"}>
      <div className="absolute left-0 size-[40px] top-0" id={isInfo ? "node-131_666" : "node-131_633"} data-name="Glass">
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
      {isInfo && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:667" data-name="Icon/info">
          <div className="absolute inset-[15%]" data-node-id="131:668" data-name="Group">
            <div className="absolute inset-[-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

export default function NutritionQuality() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="134:1024" data-name="Nutrition · Quality">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="134:1025" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="134:1026">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="134:1027" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="134:1028" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="134:1040">
        Nutrition
      </p>
      <CircleButton className="absolute left-[337px] size-[40px] top-[54px]" icon="Info" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[20px] text-[color:var(--carbon,#151515)] top-[112px] tracking-[-0.2px] whitespace-nowrap" data-node-id="134:1047">
        Food quality
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[276px] left-[14px] overflow-clip rounded-[24px] top-[146px] w-[365px]" data-node-id="134:1048" data-name="Contributors">
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[14px]" data-node-id="134:1049" data-name="Icon/leaf">
          <div className="absolute inset-[20%_19.81%_20%_20%]" data-node-id="134:1050" data-name="Group">
            <div className="absolute inset-[-6.67%_-6.64%_-6.67%_-6.65%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="134:1052">
          Vegetables
        </p>
        <div className="absolute h-[20px] left-[204px] top-[13px] w-[100px]" data-node-id="134:1053" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[100px]" data-node-id="134:1054" data-name="Track" />
          <div className="absolute bg-[var(--recovery,#24a567)] h-[6px] left-0 rounded-[3px] top-[7px] w-[80px]" data-node-id="134:1055" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[329px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[15px] whitespace-nowrap" data-node-id="134:1056">
          +3
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[48px] top-[45px] w-[299px]" data-node-id="134:1057" data-name="Hairline" />
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[60px]" data-node-id="134:1058" data-name="Icon/grain">
          <div className="absolute inset-[20%_32.5%_15%_32.5%]" data-node-id="134:1059" data-name="Group">
            <div className="absolute inset-[-6.15%_-11.43%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[60px] whitespace-nowrap" data-node-id="134:1061">
          Whole grains
        </p>
        <div className="absolute h-[20px] left-[204px] top-[59px] w-[100px]" data-node-id="134:1062" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[100px]" data-node-id="134:1063" data-name="Track" />
          <div className="absolute bg-[var(--recovery,#24a567)] h-[6px] left-0 rounded-[3px] top-[7px] w-[35px]" data-node-id="134:1064" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[332px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[61px] whitespace-nowrap" data-node-id="134:1065">
          +1
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[48px] top-[91px] w-[299px]" data-node-id="134:1066" data-name="Hairline" />
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[106px]" data-node-id="134:1067" data-name="Icon/drop">
          <div className="absolute bottom-[17.5%] left-1/4 right-1/4 top-[15%]" data-node-id="134:1068" data-name="Group">
            <div className="absolute inset-[-5.93%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup4} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[106px] whitespace-nowrap" data-node-id="134:1070">
          Healthy oils
        </p>
        <div className="absolute h-[20px] left-[204px] top-[105px] w-[100px]" data-node-id="134:1071" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[100px]" data-node-id="134:1072" data-name="Track" />
          <div className="absolute bg-[var(--recovery,#24a567)] h-[6px] left-0 rounded-[3px] top-[7px] w-[60px]" data-node-id="134:1073" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[330px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[107px] whitespace-nowrap" data-node-id="134:1074">
          +2
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[48px] top-[137px] w-[299px]" data-node-id="134:1075" data-name="Hairline" />
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[152px]" data-node-id="134:1076" data-name="Icon/fruit">
          <div className="absolute inset-[15%_24.61%_17.5%_24.61%]" data-node-id="134:1077" data-name="Group">
            <div className="absolute inset-[-5.93%_-7.88%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup5} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[152px] whitespace-nowrap" data-node-id="134:1079">
          Fruit
        </p>
        <div className="absolute h-[20px] left-[204px] top-[151px] w-[100px]" data-node-id="134:1080" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[100px]" data-node-id="134:1081" data-name="Track" />
          <div className="absolute bg-[var(--recovery,#24a567)] h-[6px] left-0 rounded-[3px] top-[7px] w-[60px]" data-node-id="134:1082" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[330px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[153px] whitespace-nowrap" data-node-id="134:1083">
          +2
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[48px] top-[183px] w-[299px]" data-node-id="134:1084" data-name="Hairline" />
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[198px]" data-node-id="134:1085" data-name="Icon/dot">
          <div className="absolute inset-[40%]" data-node-id="134:1086" data-name="Group">
            <div className="absolute inset-[-20%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup6} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[198px] whitespace-nowrap" data-node-id="134:1088">
          Nuts and legumes
        </p>
        <div className="absolute h-[20px] left-[204px] top-[197px] w-[100px]" data-node-id="134:1089" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[100px]" data-node-id="134:1090" data-name="Track" />
          <div className="absolute bg-[var(--recovery,#24a567)] left-0 rounded-[3px] size-[6px] top-[7px]" data-node-id="134:1091" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[338px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[199px] whitespace-nowrap" data-node-id="134:1092">
          0
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[48px] top-[229px] w-[299px]" data-node-id="134:1093" data-name="Hairline" />
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[244px]" data-node-id="134:1094" data-name="Icon/fish">
          <div className="absolute bottom-1/4 left-[15%] right-[15%] top-1/4" data-node-id="134:1095" data-name="Group">
            <div className="absolute inset-[-8%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup7} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[244px] whitespace-nowrap" data-node-id="134:1097">
          Omega-3
        </p>
        <div className="absolute h-[20px] left-[204px] top-[243px] w-[100px]" data-node-id="134:1098" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[100px]" data-node-id="134:1099" data-name="Track" />
          <div className="absolute bg-[var(--recovery,#24a567)] h-[6px] left-0 rounded-[3px] top-[7px] w-[30px]" data-node-id="134:1100" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[332px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[245px] whitespace-nowrap" data-node-id="134:1101">
          +1
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[20px] text-[color:var(--carbon,#151515)] top-[440px] tracking-[-0.2px] whitespace-nowrap" data-node-id="134:1102">
        Trends
      </p>
      <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[371px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-right top-[445px] whitespace-nowrap" data-node-id="134:1103">
        Last 7 days
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[472px] w-[178px]" data-node-id="134:1104" data-name="Nutrition score">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="134:1105" data-name="Icon/fork">
          <div className="absolute inset-[15%_30%]" data-node-id="134:1106" data-name="Group">
            <div className="absolute inset-[-5.71%_-10%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup8} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="134:1108">
          Nutrition score
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="134:1109">
          78
        </p>
        <div className="absolute left-[139px] size-[6px] top-[50px]" data-node-id="137:1027" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[149px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[46px] whitespace-nowrap" data-node-id="134:1110">
          +4
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[472px] w-[178px]" data-node-id="134:1111" data-name="Protein">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="134:1112" data-name="Icon/bolt">
          <div className="absolute inset-[12.5%_22.5%]" data-node-id="134:1113" data-name="Group">
            <div className="absolute inset-[-5.33%_-7.27%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup9} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="134:1115">
          Protein
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="134:1116">
          118
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[46px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="134:1117">
          g/day
        </p>
        <div className="absolute left-[130px] size-[6px] top-[50px]" data-node-id="137:1028" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[140px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[46px] whitespace-nowrap" data-node-id="134:1118">
          +6%
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[556px] w-[178px]" data-node-id="134:1119" data-name="Net energy">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="134:1120" data-name="Icon/flame">
          <div className="absolute bottom-[12.5%] left-1/4 right-1/4 top-[20%]" data-node-id="134:1121" data-name="Group">
            <div className="absolute inset-[-5.93%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup10} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="134:1123">
          Net energy
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="134:1124">
          −320
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[64px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="134:1125">
          kcal/day
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[164px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[46px] whitespace-nowrap" data-node-id="134:1126">
          Deficit
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[556px] w-[178px]" data-node-id="134:1127" data-name="Meals">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="134:1128" data-name="Icon/clock">
          <div className="absolute inset-[15%]" data-node-id="134:1129" data-name="Group">
            <div className="absolute inset-[-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup11} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="134:1132">
          Meals
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="134:1133">
          3.2
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[45px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="134:1134">
          per day
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[20px] text-[color:var(--carbon,#151515)] top-[652px] tracking-[-0.2px] whitespace-nowrap" data-node-id="134:1135">
        Timeline
      </p>
      <div className="[word-break:break-word] absolute bg-[var(--pure,white)] h-[132px] leading-[normal] left-[14px] not-italic overflow-clip rounded-[24px] top-[686px] w-[365px] whitespace-nowrap" data-node-id="134:1136" data-name="Timeline">
        <p className="absolute font-['Inter:Regular'] font-normal left-[18px] text-[12px] text-[color:var(--muted,#6c6c73)] top-[15px]" data-node-id="134:1137">
          07:30
        </p>
        <p className="absolute font-['Inter:Medium'] font-medium left-[70px] text-[14px] text-[color:var(--carbon,#151515)] top-[14px]" data-node-id="134:1138">
          Breakfast
        </p>
        <p className="absolute font-['Inter:Regular'] font-normal left-[294px] text-[13px] text-[color:var(--muted,#6c6c73)] top-[14px]" data-node-id="134:1139">
          420 kcal
        </p>
        <p className="absolute font-['Inter:Regular'] font-normal left-[18px] text-[12px] text-[color:var(--muted,#6c6c73)] top-[55px]" data-node-id="134:1140">
          12:45
        </p>
        <p className="absolute font-['Inter:Medium'] font-medium left-[70px] text-[14px] text-[color:var(--carbon,#151515)] top-[54px]" data-node-id="134:1141">
          Lunch
        </p>
        <p className="absolute font-['Inter:Regular'] font-normal left-[294px] text-[13px] text-[color:var(--muted,#6c6c73)] top-[54px]" data-node-id="134:1142">
          640 kcal
        </p>
        <p className="absolute font-['Inter:Regular'] font-normal left-[18px] text-[12px] text-[color:var(--muted,#6c6c73)] top-[95px]" data-node-id="134:1143">
          19:10
        </p>
        <p className="absolute font-['Inter:Medium'] font-medium left-[70px] text-[14px] text-[color:var(--carbon,#151515)] top-[94px]" data-node-id="134:1144">
          Dinner
        </p>
        <p className="absolute font-['Inter:Regular'] font-normal left-[295px] text-[13px] text-[color:var(--muted,#6c6c73)] top-[94px]" data-node-id="134:1145">
          785 kcal
        </p>
      </div>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1402" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1403" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1404" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1405" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1410" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}