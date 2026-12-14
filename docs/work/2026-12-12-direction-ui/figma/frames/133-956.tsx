const assetPathPrefix = "https://www.figma.com/api/mcp/asset/e53997e9-ab0f-43f2-ba44-62620789f218";
const imgIcon = `${assetPathPrefix}/f80c4bd617d3df0c.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/ba4f0f73069a6f5a.svg`;
const imgGroup1 = `${assetPathPrefix}/e00607d2ab821aad.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgStateDot = `${assetPathPrefix}/270fcf3a03e7e763.svg`;
const imgGroup2 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;
const imgDial = `${assetPathPrefix}/29d1878b71b88a63.svg`;
const imgStateDot1 = `${assetPathPrefix}/d6e05d93c0868b6c.svg`;
const imgDial1 = `${assetPathPrefix}/c4f4404b105696e1.svg`;
const imgGroup3 = `${assetPathPrefix}/ffc16317d9b8629a.svg`;
const imgGroup4 = `${assetPathPrefix}/2ebf9737664b0668.svg`;
const imgGroup5 = `${assetPathPrefix}/7cc14a9a69a3a588.svg`;
const imgGroup6 = `${assetPathPrefix}/2fbb60308ce1b305.svg`;
const imgGroup7 = `${assetPathPrefix}/6e3efdb5c701e02d.svg`;
const imgGroup8 = `${assetPathPrefix}/5c9c92499eb5d888.svg`;
const imgHitQuickAdd = `${assetPathPrefix}/80282225fa1335d1.svg`;

type TabBarProps = {
  className?: string;
  active?: "Train";
};

function TabBar({ className, active = "Train" }: TabBarProps) {
  return (
    <div className={className || "h-[62px] relative w-[363px]"} data-node-id="131:560">
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[62px] left-0 overflow-clip rounded-[31px] shadow-[0px_10px_28px_0px_#14141f24] top-0 w-[296px]" data-node-id="131:561" data-name="Tab bar">
        <div className="absolute left-[28px] size-[22px] top-[9px]" data-node-id="131:562" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[39.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:564">
          Today
        </p>
        <div className="absolute bg-[#e9e9ed] h-[50px] left-[78px] rounded-[25px] top-[5px] w-[66px]" data-node-id="131:565" data-name="Active" />
        <div className="absolute left-[100px] size-[22px] top-[9px]" data-node-id="131:566" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon1} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[111px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:569">
          Train
        </p>
        <div className="absolute left-[172px] size-[22px] top-[9px]" data-node-id="131:570" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon2} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[183px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:572">
          Fuel
        </p>
        <div className="absolute left-[244px] size-[22px] top-[9px]" data-node-id="131:573" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon3} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[255px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:575">
          Health
        </p>
      </div>
      <div className="absolute left-[307px] size-[56px] top-[3px]" data-node-id="131:576" data-name="Quick add">
        <div className="absolute inset-[-32.14%_-50%_-67.86%_-50%]">
          <img alt="" className="block max-w-none size-full" src={imgQuickAdd} />
        </div>
      </div>
      <div className="absolute left-[324px] size-[22px] top-[20px]" data-node-id="131:577" data-name="Icon">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon4} />
      </div>
    </div>
  );
}

type CircleButtonProps = {
  className?: string;
  icon?: "More" | "Calendar";
};

function CircleButton({ className, icon = "More" }: CircleButtonProps) {
  const isCalendar = icon === "Calendar";
  return (
    <div className={className || "relative size-[40px]"} id={isCalendar ? "node-131_659" : "node-131_642"}>
      <div className="absolute left-0 size-[40px] top-0" id={isCalendar ? "node-131_660" : "node-131_643"} data-name="Glass">
        <div className="absolute inset-[-40%_-60%_-80%_-60%]">
          <img alt="" className="block max-w-none size-full" src={imgGlass} />
        </div>
      </div>
      {icon === "More" && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:644" data-name="Icon/more">
          <div className="absolute inset-[47%_22%]" data-node-id="131:645" data-name="Group">
            <div className="absolute inset-[-66.67%_-7.14%]">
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

export default function TrainLoad() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="133:956" data-name="Train · Load">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="133:957" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="133:958">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="133:959" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="133:960" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" icon="Calendar" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[196.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="133:973">
        Train
      </p>
      <CircleButton className="absolute left-[337px] size-[40px] top-[54px]" />
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[20px] text-[color:var(--carbon,#151515)] top-[112px] tracking-[-0.2px] whitespace-nowrap" data-node-id="133:981">
        Training load
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[188px] left-[14px] overflow-clip rounded-[24px] top-[146px] w-[178px]" data-node-id="133:982" data-name="Cardio load">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="133:983">
          Cardio
        </p>
        <div className="absolute left-[16px] size-[6px] top-[38px]" data-node-id="137:1021" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[26px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[32px] whitespace-nowrap" data-node-id="133:984">
          Peaking
        </p>
        <div className="absolute left-[148px] overflow-clip size-[16px] top-[14px]" data-node-id="133:985" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="133:986" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute left-[29px] size-[120px] top-[62px]" data-node-id="133:988" data-name="Dial">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDial} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[73px] not-italic text-[30px] text-[color:var(--carbon,#151515)] top-[98px] tracking-[-0.9px] whitespace-nowrap" data-node-id="133:992">
          17
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[49px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[160px] whitespace-nowrap" data-node-id="133:993">
          Optimal 14 – 22
        </p>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[188px] left-[202px] overflow-clip rounded-[24px] top-[146px] w-[178px]" data-node-id="133:994" data-name="Muscular load">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="133:995">
          Muscular
        </p>
        <div className="absolute left-[16px] size-[6px] top-[38px]" data-node-id="137:1022" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot1} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[26px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[32px] whitespace-nowrap" data-node-id="133:996">
          Building
        </p>
        <div className="absolute left-[148px] overflow-clip size-[16px] top-[14px]" data-node-id="133:997" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="133:998" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute left-[29px] size-[120px] top-[62px]" data-node-id="133:1000" data-name="Dial">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDial1} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[73px] not-italic text-[30px] text-[color:var(--carbon,#151515)] text-left top-[98px] tracking-[-0.9px] whitespace-nowrap" data-node-id="133:1004">
          18
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[49px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[160px] whitespace-nowrap" data-node-id="133:1005">
          Optimal 17 – 38
        </p>
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[20px] text-[color:var(--carbon,#151515)] top-[352px] tracking-[-0.2px] whitespace-nowrap" data-node-id="133:1006">
        Cardio
      </p>
      <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[371px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-right top-[357px] whitespace-nowrap" data-node-id="133:1007">
        Edit
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[384px] w-[178px]" data-node-id="133:1008" data-name="Active time">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="133:1009" data-name="Icon/clock">
          <div className="absolute inset-[15%]" data-node-id="133:1010" data-name="Group">
            <div className="absolute inset-[-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="133:1013">
          Active time
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="133:1014">
          12:56
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[66px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="133:1015">
          h
        </p>
        <div className="absolute left-[130px] size-[6px] top-[50px]" data-node-id="137:1023" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot1} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[140px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[46px] whitespace-nowrap" data-node-id="133:1016">
          +8%
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[384px] w-[178px]" data-node-id="133:1017" data-name="Active energy">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="133:1018" data-name="Icon/flame">
          <div className="absolute bottom-[12.5%] left-1/4 right-1/4 top-[20%]" data-node-id="133:1019" data-name="Group">
            <div className="absolute inset-[-5.93%_-8%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup4} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="133:1021">
          Active energy
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="133:1022">
          4,316
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[66px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="133:1023">
          kcal
        </p>
        <div className="absolute left-[130px] size-[6px] top-[50px]" data-node-id="137:1024" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot1} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[140px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[46px] whitespace-nowrap" data-node-id="133:1024">
          +5%
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[468px] w-[178px]" data-node-id="133:1025" data-name="VO₂ max">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="133:1026" data-name="Icon/wind">
          <div className="absolute inset-[15%_12.5%_15%_15%]" data-node-id="133:1027" data-name="Group">
            <div className="absolute inset-[-5.71%_-5.52%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup5} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="133:1029">
          VO₂ max
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="133:1030">
          48
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[41px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="133:1031">
          ml/kg/min
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[468px] w-[178px]" data-node-id="133:1032" data-name="HR recovery">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="133:1033" data-name="Icon/heart">
          <div className="absolute inset-[22.9%_17.46%_17.5%_17.46%]" data-node-id="133:1034" data-name="Group">
            <div className="absolute inset-[-6.71%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup6} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="133:1036">
          HR recovery
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="133:1037">
          32
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[40px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="133:1038">
          bpm
        </p>
        <div className="absolute left-[140px] size-[6px] top-[50px]" data-node-id="137:1025" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot1} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[150px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[46px] whitespace-nowrap" data-node-id="133:1039">
          +2
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[20px] text-[color:var(--carbon,#151515)] top-[562px] tracking-[-0.2px] whitespace-nowrap" data-node-id="133:1040">
        Strength
      </p>
      <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[371px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-right top-[567px] whitespace-nowrap" data-node-id="133:1041">
        Edit
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[594px] w-[178px]" data-node-id="133:1042" data-name="Total sets">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="133:1043" data-name="Icon/dumbbell">
          <div className="absolute inset-[30%_15%]" data-node-id="133:1044" data-name="Group">
            <div className="absolute inset-[-10%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup7} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="133:1046">
          Total sets
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="133:1047">
          46
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[164px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[46px] whitespace-nowrap" data-node-id="133:1048">
          7 days
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[594px] w-[178px]" data-node-id="133:1049" data-name="Volume">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="133:1050" data-name="Icon/chart">
          <div className="absolute inset-[20%]" data-node-id="133:1051" data-name="Group">
            <div className="absolute inset-[-6.67%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup8} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="133:1053">
          Volume
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="133:1054">
          8,420
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[69px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="133:1055">
          kg
        </p>
        <div className="absolute left-[130px] size-[6px] top-[50px]" data-node-id="137:1026" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot1} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[140px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[46px] whitespace-nowrap" data-node-id="133:1056">
          +6%
        </p>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[130px] left-[14px] overflow-clip rounded-[24px] top-[680px] w-[365px]" data-node-id="133:1057" data-name="Muscle freshness">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="133:1058">
          Muscle freshness
        </p>
        <div className="absolute left-[331px] overflow-clip size-[16px] top-[14px]" data-node-id="133:1059" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="133:1060" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[46px] whitespace-nowrap" data-node-id="133:1062">
          Chest
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[142px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[47px] whitespace-nowrap" data-node-id="133:1063">
          100 %
        </p>
        <div className="absolute h-[20px] left-[18px] top-[60px] w-[155px]" data-node-id="133:1064" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[155px]" data-node-id="133:1065" data-name="Track" />
          <div className="absolute bg-[var(--recovery,#24a567)] h-[6px] left-0 rounded-[3px] top-[7px] w-[155px]" data-node-id="133:1066" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[192px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[46px] whitespace-nowrap" data-node-id="133:1067">
          Lats
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[321px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[47px] whitespace-nowrap" data-node-id="133:1068">
          90 %
        </p>
        <div className="absolute h-[20px] left-[192px] top-[60px] w-[155px]" data-node-id="133:1069" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[155px]" data-node-id="133:1070" data-name="Track" />
          <div className="absolute bg-[var(--recovery,#24a567)] h-[6px] left-0 rounded-[3px] top-[7px] w-[140px]" data-node-id="133:1071" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[86px] whitespace-nowrap" data-node-id="133:1072">
          Quads
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[147px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[87px] whitespace-nowrap" data-node-id="133:1073">
          40 %
        </p>
        <div className="absolute h-[20px] left-[18px] top-[100px] w-[155px]" data-node-id="133:1074" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[155px]" data-node-id="133:1075" data-name="Track" />
          <div className="absolute bg-[var(--strain,#ff6334)] h-[6px] left-0 rounded-[3px] top-[7px] w-[62px]" data-node-id="133:1076" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[192px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[86px] whitespace-nowrap" data-node-id="133:1077">
          Glutes
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[321px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[87px] whitespace-nowrap" data-node-id="133:1078">
          55 %
        </p>
        <div className="absolute h-[20px] left-[192px] top-[100px] w-[155px]" data-node-id="133:1079" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[155px]" data-node-id="133:1080" data-name="Track" />
          <div className="absolute bg-[var(--sleep,#7862e9)] h-[6px] left-0 rounded-[3px] top-[7px] w-[85px]" data-node-id="133:1081" data-name="Value" />
        </div>
      </a>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1382" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1383" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1384" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1385" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1390" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}