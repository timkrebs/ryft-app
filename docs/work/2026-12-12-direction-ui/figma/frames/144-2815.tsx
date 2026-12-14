const assetPathPrefix = "https://www.figma.com/api/mcp/asset/17083b7a-ae29-45f6-bd73-278d437e8f5d";
const imgIcon = `${assetPathPrefix}/f80c4bd617d3df0c.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgAvatar = `${assetPathPrefix}/6d6758ea97812253.svg`;
const imgGroup = `${assetPathPrefix}/244ea616dd3c83cf.svg`;
const imgGroup1 = `${assetPathPrefix}/ffc16317d9b8629a.svg`;
const imgEmptyIcon = `${assetPathPrefix}/d04b02f37b534687.svg`;
const imgGroup2 = `${assetPathPrefix}/eccaebb146490f60.svg`;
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

export default function TrainEmpty() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="144:2815" data-name="Train · Empty">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="144:2816" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="144:2817">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="144:2818" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="144:2819" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="144:2827">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="144:2828" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="144:2829">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="144:2830">
        Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="144:2831">
        Train
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[164px] w-[178px]" data-node-id="144:2832" data-name="Steps">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="144:2833" data-name="Icon/walk">
          <div className="absolute bottom-[10%] left-[32.5%] right-1/4 top-[12.5%]" data-node-id="144:2834" data-name="Group">
            <div className="absolute inset-[-5.16%_-9.41%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="144:2837">
          Steps
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="144:2838">
          0
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[30px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="144:2839">
          of 10,000
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[164px] w-[178px]" data-node-id="144:2840" data-name="Active time">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="144:2841" data-name="Icon/clock">
          <div className="absolute inset-[15%]" data-node-id="144:2842" data-name="Group">
            <div className="absolute inset-[-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="144:2845">
          Active time
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="144:2846">
          0
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[30px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="144:2847">
          of 150 min
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[262px] left-[14px] overflow-clip rounded-[24px] top-[250px] w-[365px]" data-node-id="144:2848" data-name="Today">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="144:2849">
          Today
        </p>
        <div className="absolute left-[154.5px] size-[56px] top-[48px]" data-node-id="144:2850" data-name="Empty icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgEmptyIcon} />
        </div>
        <div className="absolute left-[170.5px] overflow-clip size-[24px] top-[64px]" data-node-id="144:2851" data-name="Icon/dumbbell">
          <div className="absolute inset-[30%_15%]" data-node-id="144:2852" data-name="Group">
            <div className="absolute inset-[-9.38%_-5.36%_-9.37%_-5.36%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[183px] not-italic text-[18px] text-[color:var(--carbon,#151515)] text-center top-[118px] whitespace-nowrap" data-node-id="144:2854">
          No activity yet
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[18px] left-[182.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[146px] w-[280px]" data-node-id="144:2855">
          Start a workout or add one you did earlier.
        </p>
        <a className="absolute bg-[var(--volt,#d1fa38)] block cursor-pointer h-[40px] left-[121px] overflow-clip rounded-[20px] top-[180px] w-[123px]" data-node-id="144:2857" data-name="Action Start workout">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[61.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[12px] whitespace-nowrap" data-node-id="144:2856">
            Start workout
          </p>
        </a>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[110px] left-[14px] overflow-clip rounded-[24px] top-[522px] w-[365px]" data-node-id="144:2858" data-name="Strain performance">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="144:2859">
          Strain performance
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[44px] whitespace-nowrap" data-node-id="144:2860">
          Your trend appears after your first workout.
        </p>
        <div className="absolute h-[20px] left-[18px] top-[70px] w-[329px]" data-node-id="144:2861" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[329px]" data-node-id="144:2862" data-name="Track" />
        </div>
      </div>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="144:3575" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="144:3577" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="144:3579" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="144:3581" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="144:3583" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}